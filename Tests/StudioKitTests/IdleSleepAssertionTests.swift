import Foundation
import IOKit.pwr_mgt
import os
@testable import StudioKit
import Testing

struct IdleSleepAssertionTests {
    private final class Ledger: Sendable {
        let counts = OSAllocatedUnfairLock(initialState: (begun: 0, ended: 0))
        var system: IdleSleepAssertion.System {
            .init(begin: { _ in self.counts.withLock { $0.begun += 1 }; return NSObject() },
                  end: { _ in self.counts.withLock { $0.ended += 1 } })
        }
        var begun: Int { counts.withLock { $0.begun } }
        var ended: Int { counts.withLock { $0.ended } }
    }

    private struct Failure: Error {}

    private func job(_ ledger: Ledger, _ work: @Sendable () async throws -> Void) async throws {
        let awake = IdleSleepAssertion(reason: "Test job", system: ledger.system)
        defer { awake.end() }
        #expect(ledger.begun == ledger.ended + 1)
        try await work()
    }

    @Test func releasesOnFinishFailureAndCancel() async throws {
        let ledger = Ledger()
        try await job(ledger) {}
        #expect(ledger.begun == 1 && ledger.ended == 1)
        await #expect(throws: Failure.self) { try await job(ledger) { throw Failure() } }
        #expect(ledger.begun == 2 && ledger.ended == 2)
        let task = Task { try await job(ledger) { try await Task.sleep(for: .seconds(60)) } }
        while ledger.begun < 3 { await Task.yield() }
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(ledger.begun == 3 && ledger.ended == 3)
    }

    @Test func endsOnceAndWhenForgotten() {
        let ledger = Ledger()
        var awake: IdleSleepAssertion? = IdleSleepAssertion(reason: "Test job", system: ledger.system)
        awake?.end()
        awake?.end()
        #expect(ledger.ended == 1)
        awake = IdleSleepAssertion(reason: "Test job", system: ledger.system)
        #expect(ledger.begun == 2 && ledger.ended == 1)
        awake = nil
        #expect(ledger.ended == 2)
    }

    /// Asks macOS itself, so a wrong option cannot pass.
    @Test func macOSHoldsAndReleasesTheRealAssertion() async throws {
        let reason = "Shadow Studio test \(UUID().uuidString)"
        func held() -> [String] {
            var all: Unmanaged<CFDictionary>?
            guard IOPMCopyAssertionsByProcess(&all) == kIOReturnSuccess,
                  let map = all?.takeRetainedValue() as? [NSNumber: [[String: Any]]] else { return [] }
            return (map[NSNumber(value: getpid())] ?? []).filter { $0[kIOPMAssertionNameKey] as? String == reason }
                .compactMap { $0[kIOPMAssertionTypeKey] as? String }
        }
        func settles(_ done: () -> Bool) async throws -> Bool {
            for _ in 0..<100 { if done() { return true }; try await Task.sleep(for: .milliseconds(20)) }
            return done()
        }
        let awake = IdleSleepAssertion(reason: reason)
        #expect(try await settles { held().contains(kIOPMAssertionTypePreventUserIdleSystemSleep) })
        awake.end()
        #expect(try await settles { held().isEmpty })
    }
}
