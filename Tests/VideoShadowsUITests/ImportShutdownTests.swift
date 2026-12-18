import StudioTestSupport
import Foundation
import Testing
@testable import VideoShadowsCore
@testable import VideoShadowsUI

@MainActor @Suite(.serialized)
struct ImportShutdownTests {
    @Test func lateViewAndRefreshCannotReopenImportAfterQuit() async throws {
        let root = StudioTestSpace.root.appending(path: "shutdown-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let tests = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let python = ProcessInfo.processInfo.environment["STUDIO_PYTHON"].map { URL(fileURLWithPath: $0) }
            ?? tests.deletingLastPathComponent().appending(path: "Engine/.venv/bin/python")
        let fixture = tests.appending(path: "VideoShadowsCoreTests/Fixtures/fake_engine.py")
        let client = EngineClient(configuration: EngineConfiguration(executable: python,
            arguments: ["-u", fixture.path], environment: ["HOME": root.path], restartDelays: [],
            requestTimeout: 1, helloTimeout: 5, stopGrace: 1))
        let model = AppModel(engine: client)
        await model.shutdown()
        // A queued .task or wake callback can execute after the window has begun closing.
        await model.start()
        #expect(await client.state == .stopped)
        #expect(await client.processIdentifier == nil)
        await model.refreshJobs()
        #expect(await client.processIdentifier == nil)
        await model.shutdown()
    }

    @Test func completedBackgroundImportsLeaveNoResults() async {
        let model = AppModel(engine: nil)
        for i in 0..<10_000 {
            let id = "batch-\(i)"
            model.handle(EngineEvent(name: "task.started", task: id, data: ["kind": "library.import"]))
            model.handle(EngineEvent(name: "task.event", task: id, data: ["type": "result", "id": .string(id)]))
            model.handle(EngineEvent(name: "task.finished", task: id, data: ["kind": "library.import", "status": "completed"]))
        }
        #expect(model.activities.isEmpty)
        print("Completed 10000 background imports. Pending records", model.taskResults.count)
        #expect(model.taskResults.count == 0)
        await model.shutdown()
    }

    @Test func restartingTheEngineReleasesAWaitingPlayer() async throws {
        let model = AppModel(engine: nil)
        _ = model.taskResults.begin()
        _ = model.taskResults.register("player", awaiting: true)
        model.taskResults.end()
        var outcome: String?
        let job = Task { outcome = await model.waitForTask("player").status }
        await Task.yield()
        #expect(model.taskResults.count == 1)
        model.handle(.state(.restarting(attempt: 1, after: 0.1)))
        #expect(model.taskResults.count == 0)
        await model.shutdown()
        await job.value
        #expect(outcome == "failed")
    }

    @Test func finishBeforeAcknowledgmentKeepsOnlyTheAwaitedResult() async {
        let results = ImportResults()
        _ = results.begin()
        _ = results.begin()
        results.store(["movie": "take.mov"], for: "clip")
        results.finish("clip", status: "completed")
        results.finish("library", status: "completed")
        #expect(results.register("library", awaiting: false) == "completed")
        results.end()
        #expect(results.register("clip", awaiting: true) == "completed")
        results.end()
        #expect(results.count == 1)
        let outcome = await results.wait("clip")
        #expect(outcome.status == "completed")
        #expect(outcome.result?["movie"]?.string == "take.mov")
        #expect(results.count == 0)
    }

    @Test func cancellationReleasesOnlyTheCurrentWaiter() async {
        let results = ImportResults()
        for turn in 0..<250 {
            _ = results.begin()
            _ = results.register("same-id", awaiting: true)
            results.end()
            let job = Task { await results.wait("same-id") }
            if turn.isMultiple(of: 2) { await Task.yield() }
            job.cancel()
            #expect(await job.value.status == "cancelled")
            results.finish("same-id", status: "completed")
            #expect(results.count == 0)
        }
    }

    @Test func interruptionPreventsOldRepliesFromClaimingNewResults() async {
        let results = ImportResults()
        let first = results.begin()
        results.interrupt("cancelled")
        let second = results.begin()
        #expect(first != second)
        results.store(["latest": true], for: "active")
        results.finish("active", status: "completed")
        _ = results.register("active", awaiting: true)
        results.end()
        results.end()
        #expect(await results.wait("active").result?["latest"]?.bool == true)
        #expect(results.count == 0)
    }
}
