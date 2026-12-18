import AppKit
import XCTest
@testable import SnapShadows

@MainActor
private final class TestPermissions: PermissionChecking {
    var failure: CaptureIssue?
    var calls = 0
    func authorize(_ request: CaptureRequest) async throws {
        calls += 1
        if let failure { throw failure }
    }
}

@MainActor
private final class SuspendedSelector: TargetSelecting {
    private var pending: CheckedContinuation<ResolvedTarget, Error>?
    var selected: (() -> Void)?
    private(set) var selections = 0
    private(set) var cleanups = 0

    func select(_ request: CaptureRequest) async throws -> ResolvedTarget {
        selections += 1
        return try await withCheckedThrowingContinuation { continuation in
            self.pending = continuation
            selected?()
        }
    }
    func cancel() {
        let waiting = pending
        pending = nil
        waiting?.resume(throwing: CancellationError())
    }
    func cleanUp() {
        cancel()
        cleanups += 1
    }
}

private actor IsolatedStore: MediaStoring {
    private(set) var attempts = 0
    func validate(_ folder: URL, recording: Bool) {}
    func checkRecordingSpace(_ folder: URL) {}
    func saveImage(_ image: CGImage, in folder: URL, format: ImageFormat, naming: FileNaming,
                   target: CaptureTarget?) throws -> CapturedMedia {
        attempts += 1
        throw CaptureIssue.pngEncoding
    }
    func finish(_ file: StagedFile, movie: MovieInfo) throws -> CapturedMedia {
        attempts += 1
        throw CaptureIssue.invalidMovie
    }
}

final class CoordinatorTests: XCTestCase {

    @MainActor
    func testQuitWhileSelectingCancelsOnceAndBlocksNewCaptureUntilVeto() async throws {
        let store = IsolatedStore()
        let selector = SuspendedSelector()
        let capture = CaptureCoordinator(permissions: TestPermissions(), selector: selector, store: store)
        let request = Preferences(defaults: MemoryPreferences()).request(.recording, .region)
        for _ in 0..<4 {
            await withCheckedContinuation { (waiting: CheckedContinuation<Void, Never>) in
                selector.selected = { waiting.resume() }
                XCTAssertTrue(capture.start(request))
            }
            let canQuit = await capture.settleForQuit(poweringOff: false) {
                XCTFail("There is no active recording to confirm")
                return false
            }
            XCTAssertTrue(canQuit)
            XCTAssertTrue(capture.isIdle)
            XCTAssertFalse(capture.start(request))
            let duplicate = await capture.settleForQuit(poweringOff: false) {
                XCTFail("Quit was already pending")
                return false
            }
            XCTAssertFalse(duplicate)
            capture.resumeAfterCancelledQuit()
        }
        XCTAssertEqual(selector.cleanups, 4)
        let writes = await store.attempts
        XCTAssertEqual(writes, 0)
    }

    @MainActor
    func testQuitBeforeAuthorizationDoesNotRequestAccess() async {
        let permissions = TestPermissions()
        let capture = CaptureCoordinator(permissions: permissions, selector: SuspendedSelector(), store: IsolatedStore())
        let request = Preferences(defaults: MemoryPreferences()).request(.recording, .display)
        XCTAssertTrue(capture.start(request))
        let result = await capture.settleForQuit(poweringOff: true) { XCTFail("Unexpected confirmation"); return false }
        XCTAssertTrue(result)
        XCTAssertEqual(permissions.calls, 0)
        XCTAssertTrue(capture.isIdle)
    }

    @MainActor
    func testRecordingQuitHonorsCancellationAndUsesTheFinalSaveResult() async {
        for power in [false, true] {
            for approval in [false, true] {
                for saved in [false, true] {
                    var events: [String] = []
                    let plan = TerminationPlan.decide(.recording, poweringOff: power)
                    let result = await plan.settle(confirm: {
                        events.append("confirm")
                        return approval
                    }, stop: { events.append("stop") }, cancel: { XCTFail("Never cancel a recording") }, saved: {
                        await Task.yield()
                        events.append("saved")
                        return saved
                    })
                    let allowed = power || approval
                    XCTAssertEqual(result, allowed && saved)
                    XCTAssertEqual(events, (power ? [] : ["confirm"]) + (allowed ? ["stop", "saved"] : []))
                }
            }
        }
    }

    @MainActor
    func testQuitWaitsForFinalizationAndNeverInterruptsIt() async {
        let plan = TerminationPlan.decide(.finalizing, poweringOff: true)
        let permitted = await plan.settle(confirm: { XCTFail("Unexpected confirmation"); return false },
                                         stop: {}, cancel: { XCTFail("Unexpected cancel") }, saved: { false })
        XCTAssertFalse(permitted)
    }

    @MainActor
    func testPermissionDeniedNeverReachesSelectionOrStorage() async throws {
        let permissions = TestPermissions()
        permissions.failure = .screenPermission
        let selector = SuspendedSelector()
        let capture = CaptureCoordinator(permissions: permissions, selector: selector)
        let options = Preferences(defaults: MemoryPreferences())
        let request = options.request(.screenshot, .region)
        let result = await withCheckedContinuation { (waiting: CheckedContinuation<CaptureIssue?, Never>) in
            capture.completed = { result, _, _ in
                if case .failure(let error) = result {
                    waiting.resume(returning: error as? CaptureIssue)
                } else {
                    waiting.resume(returning: nil)
                }
            }
            XCTAssertTrue(capture.start(request))
            XCTAssertFalse(capture.start(request))
        }
        XCTAssertEqual(result, .screenPermission)
        XCTAssertEqual(selector.selections, 0)
        XCTAssertEqual(permissions.calls, 1)
        XCTAssertEqual(selector.cleanups, 1)
        XCTAssertNil(capture.latest)
        XCTAssertTrue(capture.isIdle)
    }

    @MainActor
    func testCancellationAndInterruptionsCleanUpAndAllowReuse() async throws {
        let store = IsolatedStore()
        let selector = SuspendedSelector()
        let capture = CaptureCoordinator(permissions: TestPermissions(), selector: selector, store: store)
        let preferences = Preferences(defaults: MemoryPreferences())
        for index in 0..<3 {
            let request = preferences.request(.screenshot, .display)
            selector.selected = { [weak capture] in
                guard let capture else { return XCTFail("Missing coordinator") }
                XCTAssertFalse(capture.start(request))
                XCTAssertEqual(capture.phase, .selecting)
                if index == 1 { capture.interrupt("Sleep") } else { capture.cancel() }
                capture.cancel()
            }
            await withCheckedContinuation { (waiting: CheckedContinuation<Void, Never>) in
                capture.completed = { result, _, _ in
                    XCTAssertNil(result)
                    waiting.resume()
                }
                XCTAssertTrue(capture.start(request))
            }
            XCTAssertTrue(capture.isIdle)
            XCTAssertNil(capture.request)
            XCTAssertNil(capture.latest)
        }
        XCTAssertEqual(selector.selections, 3)
        XCTAssertEqual(selector.cleanups, 3)
        let writes = await store.attempts
        XCTAssertEqual(writes, 0)
    }

    @MainActor
    func testCancelBeforeFirstAwaitAvoidsPermissionPrompt() async {
        let permissions = TestPermissions()
        let selector = SuspendedSelector()
        let capture = CaptureCoordinator(permissions: permissions, selector: selector)
        let request = Preferences(defaults: MemoryPreferences()).request(.recording, .window)
        await withCheckedContinuation { (waiting: CheckedContinuation<Void, Never>) in
            capture.completed = { result, _, _ in
                XCTAssertNil(result)
                waiting.resume()
            }
            XCTAssertTrue(capture.start(request))
            capture.cancel()
        }
        XCTAssertEqual(permissions.calls, 0)
        XCTAssertEqual(selector.selections, 0)
        XCTAssertTrue(capture.isIdle)
    }
}
