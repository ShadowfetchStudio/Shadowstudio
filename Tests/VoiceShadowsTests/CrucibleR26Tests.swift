import StudioTestSupport
import Foundation
import Testing
@testable import VoiceShadows

@Suite struct CrucibleR26Tests {
    @Test @MainActor func staleCancelledRenderCannotCancelSubsequentRender() async throws {
        let root = StudioTestSpace.root.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let script = root.appendingPathComponent("fake-worker.py")
        try """
        import json, sys, time
        for line in sys.stdin:
            req = json.loads(line)
            if req.get("type") == "cancel":
                sys.stdout.write(json.dumps({"id": req["id"], "event": "cancelled"}) + "\\n")
                sys.stdout.flush()
                continue
            rid = req["id"]
            out = req["output"]
            time.sleep(0.15)
            open(out, "wb").write(b"ok")
            sys.stdout.write(json.dumps({"id": rid, "event": "done", "output": out}) + "\\n")
            sys.stdout.flush()
        """.write(to: script, atomically: true, encoding: .utf8)

        let py = ProcessInfo.processInfo.environment["STUDIO_PYTHON"] ?? "/usr/bin/python3"
        let launch = EngineWorker.Launch(python: URL(fileURLWithPath: py), engineScript: script, runtimeDir: root)
        let worker = EngineWorker(idleTimeout: .seconds(5))
        worker.cancelGrace = .seconds(1)
        defer { worker.shutDown() }

        func makeReq(_ out: String) -> EngineWorker.RenderRequest {
            EngineWorker.RenderRequest(reference: "", transcriptFile: "", scriptFile: "", output: out,
                                       trimStart: 0, trimEnd: 0, cleanAudio: false, mp3Optimize: false,
                                       temperature: 0.7, topP: 0.9, repetitionPenalty: 1.0, speed: 1.0, seed: nil)
        }
        let req1 = makeReq(root.appendingPathComponent("out1.wav").path)
        let req2 = makeReq(root.appendingPathComponent("out2.wav").path)

        // Start a render from an already-cancelled Task so onCancel queues a MainActor Task.
        let cancelledTask = Task { @MainActor in
            try await worker.render(req1, launch: launch) { _ in }
        }
        cancelledTask.cancel()
        _ = await cancelledTask.result

        // Immediately start req2 on the same MainActor turn before the stale onCancel Task runs.
        let outcome = try await worker.render(req2, launch: launch) { _ in }
        #expect(outcome.exitCode == 0, "Stale onCancel from req1 cancelled req2: exitCode=\(outcome.exitCode)")
    }
}
