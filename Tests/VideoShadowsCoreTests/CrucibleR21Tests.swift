import Foundation
import Testing
@testable import VideoShadowsCore

@Suite(.serialized) struct CrucibleR21Tests {
    @Test func cancellingRoutineRequestDoesNotKillHealthyEngine() async throws {
        let client = Repo.fakeClient()
        defer { Task { await client.shutdown() } }
        _ = try await client.start()
        let initialPID = try #require(await client.processIdentifier)

        _ = try await client.request("brief_pause")
        let body = String(repeating: "x", count: 524288)
        let write = Task { try await client.request("echo", ["text": .string(body)]) }
        try await Task.sleep(for: .milliseconds(100))
        write.cancel()
        await #expect(throws: CancellationError.self) { try await write.value }
        // A cancelled caller must leave other requests on the same session usable.
        for _ in 0..<20 {
            let ping = Task { try await client.request("ping") }
            await Task.yield()
            ping.cancel()
            _ = try? await ping.value
        }
        _ = try await client.request("ping")
        #expect(await client.processIdentifier == initialPID, "Cancelling a routine request restarted the engine")
    }
}
