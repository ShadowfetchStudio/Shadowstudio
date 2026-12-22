import StudioTestSupport
import Foundation
import Testing
@testable import VideoShadowsCore

/// Repository paths derived from this file, so tests run from any checkout.
enum Repo {
    static let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().appendingPathComponent("Engine")
    static let python = ProcessInfo.processInfo.environment["STUDIO_PYTHON"].map { URL(fileURLWithPath: $0) }
        ?? root.appendingPathComponent(".venv/bin/python")
    static let fakeEngine = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/fake_engine.py")

    static func tempDir() -> URL {
        let url = StudioTestSpace.root.appendingPathComponent("vs-tests-" + UUID().uuidString)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    /// Environment for any engine launched by tests: throwaway HOME, no preference migration.
    static func environment(home: URL) -> [String: String] {
        var env = ProcessInfo.processInfo.environment
        env["HOME"] = home.path
        env["VIDEOSHADOWS_HOME"] = home.appendingPathComponent("data").path
        env["VIDEOSHADOWS_SKIP_PREFERENCES_MIGRATION"] = "1"
        env["PYTHONPATH"] = root.path
        return env
    }

    static func fakeClient(restartDelays: [Double] = [0.1, 0.2], extraEnv: [String: String] = [:], requestTimeout: Double = 30,
                           helloTimeout: Double = 30, stopGrace: Double = 1.5) -> EngineClient {
        var env = environment(home: tempDir())
        env.merge(extraEnv) { $1 }
        return EngineClient(configuration: EngineConfiguration(
            executable: python, arguments: ["-u", fakeEngine.path], environment: env, clientName: "tests",
            restartDelays: restartDelays, stableAfter: 60, requestTimeout: requestTimeout, helloTimeout: helloTimeout, stopGrace: stopGrace))
    }
}

func isAlive(_ pid: Int32) -> Bool { kill(pid, 0) == 0 }

func waitUntil(_ timeout: Double = 15, _ condition: @Sendable () async -> Bool) async -> Bool {
    let end = Date().addingTimeInterval(timeout)
    while Date() < end {
        if await condition() { return true }
        try? await Task.sleep(for: .milliseconds(50))
    }
    return false
}

@Suite("Decoding")
struct DecodingTests {
    @Test func jobDecodesWithDefaultsAndUnknownStatus() throws {
        let json: JSONValue = ["id": "abc", "status": "mystery", "title": "T", "options": ["destination": "/x", "quality": "720"],
                               "not_before": 12, "is_clip": true]
        let job: Job = try json.decode()
        #expect(job.status == .failed)
        #expect(job.options.quality == "720")
        #expect(job.options.retries == 3)
        #expect(job.notBefore == 12)
        #expect(job.isClip)
        #expect(job.displayTitle == "T")
    }

    @Test func optionsRoundTripUsesSnakeCase() throws {
        var options = OutputOptions(destination: "/m")
        options.audioOnly = true
        options.audioFormat = "flac"
        let json = try JSONValue.from(options)
        #expect(json["audio_only"] == true)
        #expect(json["audio_format"] == "flac")
        #expect(json["audioOnly"] == nil)
        #expect(try json.decode(OutputOptions.self) == options)
        #expect(options.summary == "Audio · FLAC")
    }

    @Test func helloAndToolsDecode() throws {
        let hello: HelloInfo = try (["protocol": 1, "engine_version": "3.0.0", "data_dir": "/d", "database": "/d/q", "ready": true,
                                     "migration": ["status": "migrated", "ok": true, "message": "Copied"]] as JSONValue).decode()
        #expect(hello.engineVersion == "3.0.0" && hello.migration?.status == "migrated")
        let tools: ToolsStatus = try (["tools": ["ffmpeg": "/bin/ffmpeg", "ffprobe": nil], "ready": false, "js_runtime": "", "tool_path": ""] as JSONValue).decode()
        #expect(tools.missing == ["ffprobe"])
    }

    @Test func lineSplitterHandlesPartialLines() {
        let splitter = LineSplitter()
        #expect(splitter.append(Data("{\"a\":".utf8)).isEmpty)
        let lines = splitter.append(Data("1}\n\n{\"b\":2}\n{\"c\"".utf8))
        #expect(lines.map { String(decoding: $0, as: UTF8.self) } == ["{\"a\":1}", "{\"b\":2}"])
    }

    @Test func numericBridgeFieldsKeepTheirMeaning() {
        #expect(JSONValue.number(1.5).int == nil)
        #expect(JSONValue.number(1).int == 1)
        let hours = Double(Int32.max) + 1
        #expect(Format.clock(hours * 3600) == "2147483648:00:00")
        #expect(Format.timecode(hours * 3600) == "2147483648:00:00.000")
    }

    @Test func hugeMetadataAndInputCannotOverflow() {
        for invalid in [Double.infinity, -.infinity, .nan, .greatestFiniteMagnitude, 1e24] {
            #expect(JSONValue.number(invalid).int == nil)
            #expect(Format.duration(invalid) == "—")
            #expect(Format.timecode(invalid) == "00:00:00.000")
            #expect(Format.clock(invalid) == "0:00")
            #expect(Format.speed(invalid) == nil)
            #expect(Format.eta(invalid) == nil)
            #expect(OutputOptions.byteLimit(invalid, minimum: 0) == nil)
        }
        #expect(OutputOptions.bandwidth(Int.max) == nil)
        #expect(OutputOptions.bandwidth(256) == 262_144)
        #expect(OutputOptions.bandwidth(Int.min) == 0)
        #expect(OutputOptions.byteLimit(0.5, minimum: 0) == 536_870_912)
        #expect(OutputOptions.byteLimit(0, minimum: 0.1) == 107_374_182)
        #expect(Format.duration(59.9) == "1:00")
        #expect(Format.clock(59.9) == "0:59")
    }

    @Test func formatting() {
        #expect(Format.duration(3725) == "1:02:05")
        #expect(Format.duration(65) == "1:05")
        #expect(Format.duration(nil) == "—")
        #expect(Format.timecode(61.5) == "00:01:01.500")
        #expect(JobStatus.completed.label == "Done")
        #expect(JobStatus.allCases.allSatisfy { !$0.symbol.isEmpty })
    }
}

@Suite("Engine client", .serialized)
struct EngineClientTests {
    @Test func requestsEventsAndErrors() async throws {
        let client = Repo.fakeClient()
        let info = try await client.start()
        #expect(info.protocolVersion == 1)
        let events = Task { () -> EngineEvent? in
            for await message in client.messages {
                if case .event(let event) = message, event.name == "task.event" { return event }
            }
            return nil
        }
        let echoed = try await client.request("echo", ["x": 1])
        #expect(echoed["x"] == 1)
        #expect(await events.value?.type == "progress")
        await #expect(throws: EngineError(code: "invalid", message: "Bad input")) { try await client.request("error") }
        #expect(try await client.request("garbage") == "after garbage")
        await client.stop()
    }

    @Test func crashFailsPendingAndRestarts() async throws {
        let client = Repo.fakeClient()
        try await client.start()
        let firstPid = try #require(await client.processIdentifier)
        await #expect(throws: EngineError.exited) { try await client.request("crash") }
        #expect(await waitUntil { await client.state.isRunning })
        let secondPid = try #require(await client.processIdentifier)
        #expect(firstPid != secondPid)
        #expect(!isAlive(firstPid))
        #expect(try await client.request("ping")["pong"] == true)
        await client.stop()
    }

    @Test func repeatedCrashesEndInFailedState() async throws {
        let client = Repo.fakeClient(restartDelays: [0.05])
        try await client.start()
        _ = try? await client.request("crash")
        #expect(await waitUntil { await client.state.isRunning })
        _ = try? await client.request("crash")
        #expect(await waitUntil {
            if case .failed = await client.state { return true }
            return false
        })
        // A user-initiated start recovers from the failed state.
        try await client.start()
        #expect(await client.state.isRunning)
        await client.stop()
    }

    @Test func cancellingARequestDoesNotBreakTheClient() async throws {
        let client = Repo.fakeClient()
        try await client.start()
        let slow = Task { try await client.request("slow") }
        try await Task.sleep(for: .milliseconds(200))
        slow.cancel()
        await #expect(throws: CancellationError.self) { try await slow.value }
        #expect(try await client.request("ping")["pong"] == true)
        await client.stop()
    }

    @Test func requestTimesOut() async throws {
        let client = Repo.fakeClient(requestTimeout: 0.5)
        try await client.start()
        await #expect(throws: EngineError.timedOut) { try await client.request("slow") }
        await client.stop()
    }

    @Test func concurrentLargeRequestsStaySeparate() async throws {
        let client = Repo.fakeClient()
        try await client.start()
        let pid = await client.processIdentifier
        try await withThrowingTaskGroup(of: Bool.self) { group in
            for index in 0..<80 {
                group.addTask {
                    let body = "\(index)" + String(repeating: "話", count: 16_384)
                    let reply = try await client.request("echo", ["text": .string(body)])
                    return reply["text"]?.string == body
                }
            }
            for try await matched in group { #expect(matched) }
        }
        #expect(await client.processIdentifier == pid)
        await client.shutdown()
    }

    @Test func cancelledRequestCannotStartAHelper() async throws {
        let client = Repo.fakeClient()
        let job = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await client.request("ping")
        }
        await #expect(throws: CancellationError.self) { try await job.value }
        #expect(await client.processIdentifier == nil)
        await client.shutdown()
    }

    @Test func blockedWriteDoesNotBlockTimeoutAndQuit() async throws {
        let client = Repo.fakeClient(requestTimeout: 0.4)
        try await client.start()
        let pid = try #require(await client.processIdentifier)
        _ = try await client.request("pause_input")
        let start = ContinuousClock.now
        let body = String(repeating: "x", count: 1_048_576)
        await #expect(throws: EngineError.timedOut) { try await client.request("echo", ["text": .string(body)]) }
        let timeout = start.duration(to: .now)
        await client.shutdown()
        let finish = start.duration(to: .now)
        print("Blocked bridge. Timeout", timeout, "shutdown", finish)
        #expect(timeout < .seconds(2))
        #expect(finish < .seconds(4))
        #expect(!isAlive(pid))
    }

    @Test func brokenOutputCannotLeaveTheFirstEngineBehind() async throws {
        let client = Repo.fakeClient(restartDelays: [0.1])
        try await client.start()
        let pid = try #require(await client.processIdentifier)
        _ = try await client.request("close_output")
        let restarted = await waitUntil(5) {
            guard let next = await client.processIdentifier, next != pid else { return false }
            return await client.state.isRunning
        }
        #expect(restarted)
        #expect(!isAlive(pid))
        await client.shutdown()
        _ = await waitUntil(8) { !isAlive(pid) }
    }

    @Test func shutdownWinsDuringHandshake() async throws {
        let client = Repo.fakeClient(extraEnv: ["FAKE_SKIP_HELLO": "1"])
        let start = Task { try await client.start() }
        let launched = await waitUntil { await client.processIdentifier != nil }
        #expect(launched)
        let pid = try #require(await client.processIdentifier)
        await client.shutdown()
        if case .success = await start.result { Issue.record("Started during shutdown") }
        #expect(!isAlive(pid))
        #expect(await client.state == .stopped)
        await #expect(throws: EngineError.notRunning) { try await client.request("ping") }
    }

    @Test func shutdownDuringColdStartupDoesNotWaitFullStopGrace() async throws {
        let client = Repo.fakeClient(extraEnv: ["FAKE_SLOW_STARTUP": "1"], stopGrace: 8)
        let start = Task { try await client.start() }
        let launched = await waitUntil { await client.processIdentifier != nil }
        #expect(launched)
        let pid = try #require(await client.processIdentifier)
        let startedShutdown = ContinuousClock.now
        await client.shutdown()
        let elapsed = startedShutdown.duration(to: .now)
        if case .success = await start.result { Issue.record("Started during shutdown") }
        #expect(!isAlive(pid))
        #expect(await client.state == .stopped)
        #expect(elapsed < .seconds(2), "Cold-startup shutdown waited \(elapsed) instead of escalating promptly")
    }

    @Test func timeoutCleansUpUnresponsiveStartup() async {
        let client = Repo.fakeClient(extraEnv: ["FAKE_SKIP_HELLO": "1"], helloTimeout: 0.5)
        await #expect(throws: EngineError.timedOut) { try await client.start() }
        #expect(await client.processIdentifier == nil)
        await client.shutdown()
    }

    @Test func twoStopsWaitForOneExit() async throws {
        let client = Repo.fakeClient()
        try await client.start()
        let pid = try #require(await client.processIdentifier)
        _ = try await client.request("ignore_eof")
        let first = Task { await client.stop() }
        let stopping = await waitUntil(1) { await client.processIdentifier == nil }
        await client.stop()
        let aliveAtSecondReturn = isAlive(pid)
        await first.value
        #expect(stopping)
        #expect(!aliveAtSecondReturn)
        #expect(!isAlive(pid))
        #expect(await client.state == .stopped)
    }

    @Test func stopLeavesNoProcessEvenIfTheEngineIgnoresEOFAndSIGTERM() async throws {
        let client = Repo.fakeClient()
        try await client.start()
        let pid = try #require(await client.processIdentifier)
        _ = try await client.request("ignore_eof")
        await client.stop()
        #expect(!isAlive(pid))
        #expect(await client.state == .stopped)
        #expect(try await client.request("ping")["pong"] == true)  // starts again on demand
        await client.stop()
    }

    @Test(arguments: ["duplicate", "loop", "error"])
    func incompleteSnapshotsNeverReachTheTable(_ mode: String) async throws {
        let client = Repo.fakeClient(extraEnv: ["FAKE_QUEUE": mode])
        await #expect(throws: EngineError.self) { try await client.jobSnapshot() }
        #expect(try await client.request("ping")["pong"] == true)
        await client.stop()
    }

    @Test func protocolMismatchIsReported() async throws {
        let client = Repo.fakeClient(extraEnv: ["FAKE_PROTOCOL": "2"])
        await #expect(throws: EngineError.self) { try await client.start() }
        #expect(await client.processIdentifier == nil)
    }

    @Test func missingExecutableIsAPlainError() async {
        let client = EngineClient(configuration: EngineConfiguration(executable: URL(fileURLWithPath: "/nonexistent/engine")))
        await #expect(throws: EngineError.self) { try await client.start() }
        if case .failed(let message) = await client.state { #expect(message.contains("could not start")) } else { Issue.record("expected failed") }
    }
}

@Suite("Real engine bridge", .serialized)
struct RealBridgeTests {
    /// SS-004: the first request used to fail at hello, so Restore could never run on a damaged library.
    @Test func damagedLibraryStillAllowsRestore() async throws {
        let home = Repo.tempDir()
        defer { try? FileManager.default.removeItem(at: home) }
        let environment = Repo.environment(home: home)
        func client(_ name: String) -> EngineClient {
            EngineClient(configuration: EngineConfiguration(executable: Repo.python,
                arguments: ["-m", "videoshadows.bridge", "--db", home.appendingPathComponent(name).path],
                environment: environment, restartDelays: []))
        }
        let backup = home.appendingPathComponent("backup.sqlite3"), copy = home.appendingPathComponent("copy.sqlite3")
        let healthy = client("healthy.sqlite3")
        _ = try await healthy.request("backup.create", ["path": .string(backup.path)])
        await healthy.shutdown()
        let damage = Data(repeating: 0x41, count: 9000), live = home.appendingPathComponent("queue.sqlite3")
        try damage.write(to: live)
        let damaged = client("queue.sqlite3")
        await #expect(throws: Never.self) {
            _ = try await damaged.request("backup.restore", ["source": .string(backup.path), "target": .string(copy.path)])
        }
        await #expect(throws: EngineError.self) { try await damaged.request("jobs.list") }
        await damaged.shutdown()
        #expect(FileManager.default.fileExists(atPath: copy.path))
        #expect(try Data(contentsOf: live) == damage)
    }

    @Test func readsCompleteQueueAcrossPages() async throws {
        let home = Repo.tempDir()
        let db = home.appendingPathComponent("queue.sqlite3")
        let count = ProcessInfo.processInfo.environment["VIDEOSHADOWS_QUEUE_STRESS"] == "1" ? 10000 : 600
        let seed = Process()
        seed.executableURL = Repo.python
        seed.environment = Repo.environment(home: home)
        seed.arguments = ["-c", """
            import json, sys
            from pathlib import Path
            from videoshadows.models import Candidate, Options
            from videoshadows.storage import Store
            store = Store(Path(sys.argv[1]))
            candidate = json.dumps(Candidate("https://example.org/video", title="例" * 100).to_dict())
            options = json.dumps(Options(destination=sys.argv[3]).public_dict())
            with store.db:
                store.db.executemany(
                    "INSERT INTO jobs(id,identity,candidate,options,status,created,updated) VALUES (?,?,?,?,'queued',?,?)",
                    [(str(i), str(i), candidate, options, i, i) for i in range(int(sys.argv[2]))],
                )
            store.close()
            """, db.path, String(count), home.path]
        try seed.run()
        seed.waitUntilExit()
        try #require(seed.terminationStatus == 0)
        let client = EngineClient(configuration: EngineConfiguration(
            executable: Repo.python, arguments: ["-m", "videoshadows.bridge", "--db", db.path],
            environment: Repo.environment(home: home)))
        do {
            let jobs = try await client.jobSnapshot()
            #expect(jobs.map(\.id) == (0..<count).map(String.init))
        } catch {
            await client.stop()
            throw error
        }
        await client.stop()
    }

    @Test func talksToThePythonBridge() async throws {
        try #require(FileManager.default.isExecutableFile(atPath: Repo.python.path), "repo .venv is required")
        let home = Repo.tempDir()
        let client = EngineClient(configuration: EngineConfiguration(
            executable: Repo.python, arguments: ["-m", "videoshadows.bridge", "--db", home.appendingPathComponent("q.sqlite3").path],
            environment: Repo.environment(home: home), helloTimeout: 120))
        let info = try await client.start()
        #expect(info.engineVersion == "3.0.0" && info.ready)
        let list = try await client.request("jobs.list")
        #expect(list["jobs"]?.array?.isEmpty == true)
        await #expect(throws: EngineError.self) { try await client.request("jobs.retry", ["ids": "nope"]) }
        let profiles = try await client.request("profiles.list")
        #expect(profiles["profiles"]?.object?.isEmpty == false)
        let pid = try #require(await client.processIdentifier)
        await client.stop()
        #expect(!isAlive(pid))
    }
}
