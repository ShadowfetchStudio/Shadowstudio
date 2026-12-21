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
        import json, sys, select, os, time
        req = json.loads(sys.stdin.readline())
        def send(**event):
            print(json.dumps(dict(id=req["id"], **event)), flush=True)
        send(type="progress", completed=0, total=1)
        deadline = time.monotonic() + 5
        while not os.path.exists(req["output"] + ".checked"):
            if time.monotonic() >= deadline:
                sys.exit(2)
            time.sleep(0.005)
        if select.select([sys.stdin], [], [], 0)[0]:
            cancel = json.loads(sys.stdin.readline())
            assert cancel["type"] == "cancel" and cancel["id"] == req["id"]
            send(type="done", status="cancelled")
        else:
            with open(req["output"], "wb") as out:
                out.write(b"ok")
            send(type="done", status="ok")
        # A missed terminal event must fail instead of treating a clean exit as success.
        sys.exit(3)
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
        guard case .failure(let error) = await cancelledTask.result, error is CancellationError else {
            Issue.record("Pre-cancelled request should throw CancellationError")
            return
        }

        // Deliver the stale cancellation explicitly once request 2 is active. Depending
        // on actor scheduling, the original handler may already have run.
        var delivered = false
        let outcome = try await worker.render(req2, launch: launch) { event in
            delivered = true
            #expect(event.id == 2)
            worker.cancel(id: 1)
            #expect(FileManager.default.createFile(atPath: req2.output + ".checked", contents: Data()))
        }
        #expect(delivered)
        #expect(outcome.exitCode == 0)
        #expect(FileManager.default.fileExists(atPath: req2.output))
    }
}
