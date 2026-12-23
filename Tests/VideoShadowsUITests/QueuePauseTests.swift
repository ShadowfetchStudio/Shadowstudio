import Foundation
import StudioTestSupport
import Testing
@testable import VideoShadowsCore
@testable import VideoShadowsUI

/// CPO-S9. The app and the real engine, with several downloads waiting on a server on this Mac that never finishes one.
@MainActor @Suite("Queue pause", .serialized)
struct QueuePauseTests {
    private final class Slow {
        let home: LibraryRestoreTests.Home
        let server = Process()
        let port: String

        /// Three waiting items and, unless `automatic` is false, the settings a new library starts with.
        init(automatic: Bool = true) throws {
            home = try LibraryRestoreTests.Home()
            let output = Pipe()
            server.executableURL = LibraryRestoreTests.Home.python
            server.environment = home.environment
            server.standardOutput = output
            server.standardError = FileHandle.nullDevice
            server.arguments = ["-u", "-c", """
                import sys, time
                from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
                from videoshadows.models import Candidate, Options
                from videoshadows.storage import Store
                class Slow(BaseHTTPRequestHandler):
                    def log_message(self, *a): pass
                    def do_HEAD(self):
                        self.send_response(200); self.send_header("Content-Type", "video/mp4"); self.send_header("Content-Length", "1000000"); self.end_headers()
                    def do_GET(self):
                        if "gone" in self.path: return self.send_error(404)
                        self.do_HEAD()
                        while True: self.wfile.write(b"\\0" * 64); time.sleep(0.2)
                server = ThreadingHTTPServer(("127.0.0.1", 0), Slow)
                server.daemon_threads = True
                store = Store(sys.argv[1])
                for name in ("one", "two", "three"):
                    store.add(Candidate(f"http://127.0.0.1:{server.server_port}/{name}.mp4", title=name, direct=True),
                              Options(destination=sys.argv[2], retries=0, min_free_bytes=0))
                if sys.argv[3] == "off": store.set_setting("auto_run", False)
                store.close()
                print(server.server_port)
                server.serve_forever()
                """, home.live.path, home.root.path, automatic ? "on" : "off"]
            try server.run()
            let line = String(decoding: output.fileHandleForReading.availableData, as: UTF8.self)
            port = line.trimmingCharacters(in: .whitespacesAndNewlines)
            try #require(Int(port) != nil)
        }

        func stop() {
            server.terminate()
            server.waitUntilExit()
            try? FileManager.default.removeItem(at: home.root)
        }
    }

    private let settle = LibraryRestoreTests().settle

    private func open(_ slow: Slow) async -> AppModel {
        let model = AppModel(engine: slow.home.client())
        await model.start()
        #expect(await settle { model.jobs.count >= 3 })
        return model
    }

    private func running(_ model: AppModel) -> [String] { model.jobs.filter { $0.status == .running }.map(\.title) }
    private func waiting(_ model: AppModel) -> Set<String> { Set(model.jobs.filter { $0.status == .queued }.map(\.title)) }

    private func pausedAndIdle(_ model: AppModel) async -> Bool {
        await settle { !model.isQueueRunning && running(model).isEmpty && waiting(model).isSuperset(of: ["one", "two", "three"]) }
    }

    @Test(arguments: [true, false])
    func nothingStartsUntilThePersonResumes(automatic: Bool) async throws {
        let slow = try Slow(automatic: automatic)
        defer { slow.stop() }
        var model = await open(slow)
        #expect(model.autoRun == automatic && !model.queuePaused)
        if automatic { await model.schedulerTick() } else { await model.toggleQueue() }
        #expect(await settle { running(model) == ["one"] })
        #expect(model.queueAction == .pause)

        await model.toggleQueue()
        #expect(await pausedAndIdle(model), "\(model.jobs.map { ($0.title, $0.status) })")
        #expect(model.queuePaused && model.queueAction == .resume)
        #expect(model.statusText == "Queue paused, 3 waiting")
        await model.schedulerTick()
        #expect(!model.isQueueRunning)
        await model.shutdown()

        model = await open(slow)
        #expect(model.queuePaused && model.queueAction == .resume)
        await model.schedulerTick()
        #expect(!model.isQueueRunning && running(model).isEmpty)

        await model.toggleQueue()
        #expect(!model.queuePaused)
        #expect(await settle { running(model) == ["one"] }, "Resume continues the item that was stopped")
        await model.shutdown()
    }

    @Test func itemsAddedWhilePausedWaitAndChosenOnesDownloadAlone() async throws {
        let slow = try Slow()
        defer { slow.stop() }
        let model = await open(slow)
        await model.toggleQueue(.pause)
        #expect(await pausedAndIdle(model))

        model.urlText = "http://127.0.0.1:\(slow.port)/four.mp4"
        await model.inspect()
        try #require(model.candidates.count == 1, "\(model.discoveryErrors)")
        await model.addChecked(start: false)
        await model.schedulerTick()
        #expect(model.jobs.count == 4 && waiting(model).count == 4 && !model.isQueueRunning)

        let three = try #require(model.jobs.first { $0.title == "three" })
        await model.runQueue(ids: [three.id])
        #expect(await settle { running(model) == ["three"] })
        #expect(model.queuePaused)
        await model.toggleQueue()
        #expect(await pausedAndIdle(model))
        await model.shutdown()
    }

    /// A second chosen item must not be forgotten because the first one is still downloading.
    @Test func chosenItemsFollowEachOtherWhileTheQueueIsPaused() async throws {
        let slow = try Slow()
        defer { slow.stop() }
        let model = await open(slow)
        await model.toggleQueue(.pause)
        #expect(await pausedAndIdle(model))
        model.urlText = "http://127.0.0.1:\(slow.port)/gone.mp4"
        await model.inspect()
        try #require(model.candidates.count == 1, "\(model.discoveryErrors)")
        await model.addChecked(start: true)
        #expect(model.isQueueRunning)
        let two = try #require(model.jobs.first { $0.title == "two" })
        await model.runQueue(ids: [two.id])
        #expect(await settle { running(model) == ["two"] })
        #expect(waiting(model) == ["one", "three"] && model.queuePaused)
        await model.shutdown()
    }

    /// SS-124. A time given to an item after it was chosen is the person's later decision.
    @Test func anItemScheduledWhileItWaitsForAnotherChosenOneKeepsItsTime() async throws {
        let slow = try Slow()
        defer { slow.stop() }
        let model = await open(slow)
        await model.toggleQueue(.pause)
        #expect(await pausedAndIdle(model))
        let ids = try ["one", "two", "three"].map { title in try #require(model.jobs.first { $0.title == title }).id }
        for id in ids { await model.runQueue(ids: [id]) }
        #expect(await settle { running(model) == ["one"] })
        let tomorrow = Date.now.addingTimeInterval(86400)
        await model.organize([ids[1]], priority: nil, notBefore: tomorrow)
        for task in model.activities.keys { await model.cancelTask(task) }
        #expect(await settle { running(model) == ["three"] }, "\(running(model))")
        let two = try #require(model.job(ids[1]))
        #expect(two.status == .queued && abs(two.notBefore - tomorrow.timeIntervalSince1970) < 1)
        await model.shutdown()
    }

    @Test func pausingAsTheLastDownloadEndsStillPauses() async throws {
        let slow = try Slow()
        defer { slow.stop() }
        let model = await open(slow)
        #expect(!model.isQueueRunning)
        // The button said Pause Queue when it was pressed. The download ended before the press was handled.
        await model.toggleQueue(.pause)
        await model.schedulerTick()
        #expect(model.queuePaused && !model.isQueueRunning)
        await model.shutdown()
    }

    @Test func stopEverythingAlsoHoldsTheQueue() async throws {
        let slow = try Slow()
        defer { slow.stop() }
        let model = await open(slow)
        await model.schedulerTick()
        #expect(await settle { running(model) == ["one"] })
        await model.stopAll()
        #expect(await pausedAndIdle(model))
        await model.schedulerTick()
        #expect(model.queuePaused && !model.isQueueRunning)
        await model.shutdown()
    }
}
