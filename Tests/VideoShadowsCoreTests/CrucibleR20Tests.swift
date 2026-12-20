import Foundation
import Testing
@testable import VideoShadowsCore

@Suite(.serialized) struct CrucibleR20Tests {
    @Test func releasingEngineClientUnderBackpressureDoesNotLeakReaderContinuation() async throws {
        var client: EngineClient? = Repo.fakeClient()
        try await client!.start()
        let work = Task { [weak client] in
            try? await client?.request("burst", ["count": .number(12_000), "size": .number(0)])
        }
        let limit = ContinuousClock.now + .seconds(5)
        while let c = client, !(await c.waitingForConsumer), ContinuousClock.now < limit {
            try await Task.sleep(for: .milliseconds(10))
        }
        let pid = await client?.processIdentifier
        #expect(await client?.waitingForConsumer == true)
        // Drop the EngineClient without calling stop() while waitingReader is suspended.
        // Without deinit cleanup this triggers SWIFT TASK CONTINUATION MISUSE and leaks the process.
        client = nil
        work.cancel()
        try await Task.sleep(for: .milliseconds(250))
        if let pid {
            // Best-effort cleanup in case test fails on baseline before fix.
            if isAlive(pid) { kill(pid, SIGKILL) }
        }
    }
}
