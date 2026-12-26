import Foundation
import os
import StudioKit
import StudioTestSupport
import Testing
@testable import VideoShadowsCore
@testable import VideoShadowsUI

@MainActor private final class Speech {
    var said: [String] = []
}

private final class SleepCount: Sendable {
    let counts = OSAllocatedUnfairLock(initialState: (begun: 0, ended: 0))
    var begun: Int { counts.withLock { $0.begun } }
    var ended: Int { counts.withLock { $0.ended } }
    var system: IdleSleepAssertion.System {
        .init(begin: { _ in self.counts.withLock { $0.begun += 1 }; return NSObject() },
              end: { _ in self.counts.withLock { $0.ended += 1 } })
    }
}

/// SS-010 and SS-050: what happens around a job that starts, finishes, fails or is cut off.
@MainActor @Suite("Import jobs", .serialized)
struct ImportJobTests {
    private func model(_ speech: Speech = Speech(), _ sleep: SleepCount = SleepCount(), engine: EngineClient? = nil) -> AppModel {
        AppModel(engine: engine, announcer: StudioAnnouncer { speech.said.append($0) }, sleep: sleep.system)
    }

    private func start(_ model: AppModel, _ kind: String, _ id: String = "t1") {
        model.handle(EngineEvent(name: "task.started", task: id, data: ["kind": .string(kind)]))
    }

    private func event(_ model: AppModel, _ data: JSONValue, _ id: String = "t1") {
        model.handle(EngineEvent(name: "task.event", task: id, data: data))
    }

    private func finish(_ model: AppModel, _ kind: String, _ status: String, _ id: String = "t1") {
        model.handle(EngineEvent(name: "task.finished", task: id, data: ["kind": .string(kind), "status": .string(status)]))
    }

    enum StartFailure: CaseIterable, Sendable { case missing, incompatible, earlyExit }

    @Test(arguments: StartFailure.allCases)
    func startupFailureAnnouncedOnce(_ failure: StartFailure) async throws {
        let home = try LibraryRestoreTests.Home()
        defer { try? FileManager.default.removeItem(at: home.root) }
        let fixture = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "VideoShadowsCoreTests/Fixtures/fake_engine.py")
        let python = LibraryRestoreTests.Home.python
        let executable = failure == .missing ? home.root.appending(path: "no-helper") : python
        let arguments = failure == .earlyExit ? ["-I", "-B", "-S", "-c", "raise SystemExit(0)"] : ["-I", "-B", "-S", fixture.path]
        let client = EngineClient(configuration: EngineConfiguration(
            executable: executable, arguments: arguments,
            environment: ["HOME": home.root.path, "CFFIXED_USER_HOME": home.root.path, "FAKE_PROTOCOL": "97"],
            restartDelays: [], helloTimeout: 15, stopGrace: 1))
        let speech = Speech(), model = model(speech, engine: client)
        // The call and its state stream can resume on the main actor in either order.
        // Wait for the terminal client state to have reached the model before counting.
        await model.start()
        let terminal = await client.state
        let received = await LibraryRestoreTests().settle { model.engineState == terminal }
        let notices = model.notices, errors = model.log.filter { $0.level == "error" }
        let process = await client.processIdentifier
        await model.shutdown()
        #expect(received)
        #expect(process == nil)
        guard case .failed(let reason) = terminal else {
            Issue.record("Expected a failed engine")
            return
        }
        #expect(notices.count == 1)
        #expect(notices.first?.kind == .error)
        #expect(notices.first?.detail == reason)
        #expect(errors.count == 1)
        #expect(speech.said == errors.map(\.message))
        switch failure {
        case .missing: #expect(reason.contains("could not start"))
        case .incompatible: #expect(reason.contains("protocol 97"))
        case .earlyExit: #expect(reason.contains("Diagnostics") && !reason.contains("restarting"))
        }
    }

    // MARK: SS-010

    @Test(arguments: ["run", "quick_download"])
    func eachDownloadIsAnnouncedOnceAndProgressNever(_ kind: String) async {
        let speech = Speech(), model = model(speech)
        model.loadFixture(jobs: Fixtures.jobs)
        start(model, kind)
        event(model, ["type": "job", "job_id": "a2", "status": "running"])
        for percent in 0..<100 { event(model, ["type": "progress", "job_id": "a2", "percent": .number(Double(percent))]) }
        event(model, ["type": "phase", "job_id": "a2", "phase": "Checking"])
        #expect(speech.said.isEmpty)
        event(model, ["type": "job", "job_id": "a2", "status": "completed"])
        #expect(speech.said == ["Downloaded Ferry Schedule Briefing."])
        event(model, ["type": "job", "job_id": "a4", "status": "failed", "error": "The server did not answer."])
        finish(model, kind, "partial")
        #expect(speech.said == ["Downloaded Ferry Schedule Briefing.", "Old Press Conference was not downloaded. The server did not answer."])
        await model.shutdown()
    }

    @Test(arguments: ["relink", "import_bundles", "export_collection", "export_excerpts", "transcribe", "correct_transcript", "doctor"])
    func otherJobsAnnounceOneResult(_ kind: String) async {
        for status in ["completed", "failed", "partial"] {
            let speech = Speech(), model = model(speech)
            start(model, kind)
            event(model, ["type": "phase", "phase": "Working"])
            if status == "failed" { event(model, ["type": "error", "message": "The disk is full."]) }
            finish(model, kind, status)
            #expect(speech.said.count == 1, "\(kind) \(status): \(speech.said)")
            #expect(speech.said.first?.contains(status == "failed" ? "The disk is full." : "finished") == true)
            await model.shutdown()
        }
    }

    @Test func clipsAndChecksThatPostTheirOwnResultAreNotAnnouncedTwice() async {
        let speech = Speech(), model = model(speech)
        start(model, "clip")
        finish(model, "clip", "completed")
        model.post(.success, "Clip saved to your library.")
        start(model, "verify", "t2")
        event(model, ["type": "verification", "job_id": "b1", "ok": false, "errors": ["The checksum changed."]], "t2")
        finish(model, "verify", "failed", "t2")
        #expect(speech.said == ["Clip saved to your library.", "A library item failed verification. The checksum changed."])
        await model.shutdown()
    }

    @Test func inspectionAnnouncesWhatItFound() async {
        let speech = Speech(), model = model(speech)
        start(model, "inspect")
        event(model, ["type": "candidate", "candidate": ["ref": "c1", "title": "One", "url": "https://example.org/1"]])
        event(model, ["type": "discovery_error", "url": "https://example.org/2", "message": "Not found."])
        finish(model, "inspect", "partial")
        #expect(speech.said == ["Found 1 item. 1 address couldn’t be read."])
        await model.shutdown()
    }

    @Test func stoppingAJobIsSilent() async {
        let speech = Speech(), model = model(speech)
        for kind in ["run", "quick_download", "inspect", "relink"] {
            start(model, kind)
            finish(model, kind, "cancelled")
        }
        #expect(speech.said.isEmpty)
        await model.shutdown()
    }

    // MARK: SS-121

    /// The message after a crash must match what the real engine makes of the download that was running.
    @Test func theMessageAfterACrashSaysHowToContinue() async throws {
        let home = try LibraryRestoreTests.Home(), restores = LibraryRestoreTests()
        defer { try? FileManager.default.removeItem(at: home.root) }
        try home.library(home.live, item: "harbor")
        let crash = Process()
        crash.executableURL = LibraryRestoreTests.Home.python
        crash.environment = home.environment
        crash.arguments = ["-c", """
            import sys
            from videoshadows.storage import Store
            store = Store(sys.argv[1])
            assert store.claim("engine that is gone")
            store.close()
            """, home.live.path]
        try crash.run()
        crash.waitUntilExit()
        try #require(crash.terminationStatus == 0)
        let model = AppModel(engine: home.client(), announcer: StudioAnnouncer { _ in })
        await model.start()
        #expect(await restores.settle { model.jobs.first?.status == .cancelled })
        model.handle(.state(.restarting(attempt: 1, after: 0.1)))
        #expect(model.notices.last?.detail == "Running downloads were interrupted. To continue one, select it in Queue and choose Retry.")
        await model.shutdown()
    }

    // MARK: SS-118

    private static let damage = "Your Import library is damaged. Restore a backup, or start with an empty library if you have none."
    private static let problem: JSONValue = ["code": "library_damaged", "message": .string(damage)]

    private func connect(_ model: AppModel, damaged: Bool) async throws {
        var info = HelloInfo(protocolVersion: 1, engineVersion: "3", dataDir: "/tmp", database: "/tmp/queue.sqlite3", ready: !damaged)
        if damaged { info.libraryError = try Self.problem.decode() }
        let before = model.log.count
        model.handle(.state(.running(info)))
        // Each time the problem is shown, the activity log gets a line.
        #expect(await LibraryRestoreTests().settle { damaged ? model.log.count > before : model.libraryProblem == nil })
    }

    @Test func aDamagedLibraryIsAnnouncedOnceWhenADownloadFindsIt() async throws {
        let speech = Speech(), model = model(speech)
        start(model, "run")
        model.handle(EngineEvent(name: "library.problem", data: Self.problem))
        event(model, ["type": "error", "code": "library_damaged", "message": .string(Self.damage)])
        finish(model, "run", "failed")
        #expect(speech.said == [Self.damage])
        // The same problem again, also after the engine starts again, is not new.
        model.handle(EngineEvent(name: "library.problem", data: Self.problem))
        model.handle(.state(.stopped))
        try await connect(model, damaged: true)
        #expect(speech.said == [Self.damage])
        // An action tried later still gives its reason.
        model.post(.error, "The backup was not saved.", Self.damage)
        #expect(speech.said == [Self.damage, "The backup was not saved. " + Self.damage])
        await model.shutdown()
    }

    @Test func aDamagedLibraryIsAnnouncedWithNoJobRunningAndAgainAfterARepair() async throws {
        let speech = Speech(), model = model(speech)
        model.handle(EngineEvent(name: "library.problem", data: Self.problem))
        #expect(speech.said == [Self.damage])
        try await connect(model, damaged: false)
        #expect(speech.said == [Self.damage])
        model.handle(EngineEvent(name: "library.problem", data: Self.problem))
        #expect(speech.said == [Self.damage, Self.damage])
        await model.shutdown()
    }

    @Test func aLibraryThatCannotBeOpenedIsAnnouncedOnceAtTheStart() async throws {
        let speech = Speech(), model = model(speech)
        try await connect(model, damaged: true)
        #expect(speech.said == [Self.damage])
        await model.shutdown()
    }

    @Test func theActionThatFindsTheDamageDoesNotRepeatIt() async {
        let speech = Speech(), model = model(speech)
        model.handle(EngineEvent(name: "library.problem", data: Self.problem))
        for _ in 1...2 { model.post(.error, "The backup was not saved.", Self.damage) }
        #expect(speech.said == [Self.damage, "The backup was not saved.", "The backup was not saved. " + Self.damage])
        #expect(model.notices.map(\.detail) == [Self.damage, Self.damage])
        await model.shutdown()
    }

    // MARK: SS-050

    enum Ending: CaseIterable, Sendable { case finished, failed, cancelled, restarting, unavailable, stopped, quit }

    @Test(arguments: ["run", "quick_download"], Ending.allCases)
    func downloadsKeepTheMacAwakeUntilTheyEnd(_ kind: String, _ ending: Ending) async {
        let sleep = SleepCount(), model = model(Speech(), sleep)
        start(model, kind)
        #expect(sleep.begun == 1 && sleep.ended == 0)
        switch ending {
        case .finished: finish(model, kind, "completed")
        case .failed: finish(model, kind, "failed")
        case .cancelled: finish(model, kind, "cancelled")
        case .restarting: model.handle(.state(.restarting(attempt: 1, after: 0.1)))
        case .unavailable: model.handle(.state(.failed("gone")))
        case .stopped: model.handle(.state(.stopped))
        case .quit: await model.shutdown()
        }
        #expect(sleep.begun == 1 && sleep.ended == 1)
        await model.shutdown()
        #expect(sleep.begun == 1 && sleep.ended == 1)
    }

    @Test func otherJobsDoNotKeepTheMacAwake() async {
        let sleep = SleepCount(), model = model(Speech(), sleep)
        start(model, "inspect")
        finish(model, "inspect", "completed")
        #expect(sleep.begun == 0)
        await model.shutdown()
    }

    /// The real engine, with an address on this Mac where nothing listens.
    @Test func realDownloadsReleaseTheMacAndAnnounceTheFailure() async throws {
        let home = try LibraryRestoreTests.Home(), restores = LibraryRestoreTests()
        defer { try? FileManager.default.removeItem(at: home.root) }
        try home.library(home.live, item: "absent.mp4", site: "http://127.0.0.1:9/")
        let speech = Speech(), sleep = SleepCount()
        let model = model(speech, sleep, engine: home.client())
        await model.start()
        #expect(await restores.settle { model.jobs.count == 1 })
        await model.runQueue()
        #expect(await restores.settle { sleep.ended == 1 && model.queueTask == nil })
        #expect(sleep.begun == 1)
        #expect(speech.said.count == 1 && speech.said.first?.hasPrefix("absent.mp4 was not downloaded.") == true, "\(speech.said)")
        await model.shutdown()
        #expect(sleep.begun == 1 && sleep.ended == 1)
    }
}
