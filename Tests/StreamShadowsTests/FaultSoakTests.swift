import XCTest
import Combine
import Darwin
@testable import StreamShadows

/// Opt-in soak: a muted slate streams through the studio's own reconnect logic to a
/// local RTMP receiver behind `FaultProxy`, while recording, for a chosen time.
/// Faults repeat in a fixed cycle: throttle, reset, stall and refuse. Once per run the
/// reconnect window is set to one minute and a long refusal checks the give-up time.
///
///     STREAMSHADOWS_FAULT_SOAK_SECONDS=1800 \
///     STREAMSHADOWS_FAULT_SOAK_OUTPUTS=1|2 STREAMSHADOWS_FAULT_SOAK_ENCODER=vt|x264 \
///     swift test -c release --filter FaultSoakTests
///
/// With two outputs only the first goes through the proxy; the second must never restart.
/// Writes `soak-events.log` and `soak-metrics.csv` beside the media in TestStorage.
final class FaultSoakTests: XCTestCase {
    private final class Keys: StreamKeyStorage, @unchecked Sendable {
        func loadStreamKey(for platform: StreamingPlatform) -> String { "" }
        func saveStreamKey(_ key: String, for platform: StreamingPlatform) -> OSStatus { errSecSuccess }
    }

    @MainActor
    private final class SilentAlerts: StudioAlertPosting {
        var posted: [StudioAlert] = []
        func prepare() {}
        func post(_ alert: StudioAlert, sound: Bool) { posted.append(alert) }
    }

    @MainActor
    private final class Journal {
        let start = ProcessInfo.processInfo.systemUptime
        let events: FileHandle
        let metrics: FileHandle
        init(folder: URL) throws {
            let eventsURL = folder.appendingPathComponent("soak-events.log")
            let metricsURL = folder.appendingPathComponent("soak-metrics.csv")
            FileManager.default.createFile(atPath: eventsURL.path, contents: nil)
            FileManager.default.createFile(atPath: metricsURL.path, contents: nil)
            events = try FileHandle(forWritingTo: eventsURL)
            metrics = try FileHandle(forWritingTo: metricsURL)
            metrics.write(Data("elapsed_s,state,xctest_rss_mib,xctest_footprint_mib,xctest_cpu_s,encoders,encoder_rss_mib,encoder_footprint_mib,encoder_cpu_s,recording_mib,proxied_mib,frames_sent,dropped,live_kbps,backlog_ms,encoder_drops,send_drops,recording_dropped,live_encoder\n".utf8))
        }
        var now: Double { ProcessInfo.processInfo.systemUptime - start }
        func log(_ line: String) {
            let text = String(format: "%9.2f ", now) + line + "\n"
            events.write(Data(text.utf8))
            FileHandle.standardOutput.write(Data(("SOAK " + text).utf8))
        }
    }

    // MARK: Process sampling

    /// Stream keys must never reach a child's arguments or environment.
    private final class KeyAudit {
        var inspected = 0, leaks: [String] = []
    }

    private struct Delivery {
        var frames = 0
        var last: Double?
        var longestGap = 0.0

        mutating func append(_ time: Double) throws {
            guard time.isFinite, time >= 0, last.map({ time > $0 }) ?? true else {
                throw CocoaError(.fileReadCorruptFile)
            }
            longestGap = max(longestGap, time - (last ?? 0))
            frames += 1
            last = time
        }

        // This test broadcasts a 30 fps slate to both receivers. A connection
        // can stay open while the encoder supplies only a few frames a second.
        func meetsFrameRate(_ fps: Double) -> Bool {
            guard let last, last > 0 else { return false }
            return Double(frames) >= 0.95 * (1 + fps * last)
        }

        func continuous(at fps: Double) -> Bool {
            longestGap <= 0.5 && meetsFrameRate(fps)
        }
    }

    func testCleanReceiverRequiresVideoProgress() throws {
        func simulate(_ frames: [Int]) throws -> Delivery {
            var result = Delivery()
            for frame in frames { try result.append(Double(frame) / 30) }
            return result
        }
        let normal = Array(0..<900)
        XCTAssertTrue(try simulate(normal).continuous(at: 30))
        XCTAssertFalse(try simulate([]).continuous(at: 30))
        XCTAssertFalse(try simulate(normal.filter { $0.isMultiple(of: 2) }).continuous(at: 30))
        let stalled = try simulate(normal.filter { !(30..<47).contains($0) })
        XCTAssertTrue(stalled.meetsFrameRate(30))
        XCTAssertFalse(stalled.continuous(at: 30))
        XCTAssertThrowsError(try simulate([0, 2, 1]))
    }

    /// Inspect the samples actually received on the untouched route. Intentional
    /// disconnects on the faulted route are assessed by the reconnect checks.
    private func delivery(_ file: URL, ffprobe: URL) throws -> Delivery {
        let probe = Process(), pipe = Pipe()
        probe.executableURL = ffprobe
        probe.arguments = ["-v", "error", "-select_streams", "v:0", "-show_entries", "packet=pts_time",
                           "-of", "csv=p=0", file.path]
        probe.standardOutput = pipe
        try probe.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        probe.waitUntilExit()
        XCTAssertEqual(probe.terminationStatus, 0)
        var result = Delivery()
        for row in String(decoding: data, as: UTF8.self).split(separator: "\n") {
            guard let pts = row.split(separator: ",").first.flatMap({ Double($0) }) else {
                throw CocoaError(.fileReadCorruptFile)
            }
            try result.append(pts)
        }
        return result
    }

    // MARK: The soak

    @MainActor
    func testStreamSurvivesInjectedNetworkFaults() async throws {
        let environment = ProcessInfo.processInfo.environment
        guard let value = environment["STREAMSHADOWS_FAULT_SOAK_SECONDS"] else {
            throw XCTSkip("Set STREAMSHADOWS_FAULT_SOAK_SECONDS (120–28800) to run the fault-injection soak.")
        }
        guard let duration = Double(value), (120...28800).contains(duration) else {
            return XCTFail("STREAMSHADOWS_FAULT_SOAK_SECONDS must be between 120 and 28800")
        }
        let outputs = environment["STREAMSHADOWS_FAULT_SOAK_OUTPUTS"] == "2" ? 2 : 1
        let isolateStorage = environment["STREAMSHADOWS_MEASURE_RECEIVER_IO"] == "1"
        if isolateStorage && outputs != 2 { return XCTFail("Receiver timing requires two outputs") }
        let encoder: VideoEncoderPreference = environment["STREAMSHADOWS_FAULT_SOAK_ENCODER"] == "x264"
            ? .softwareX264 : .hardwareVideoToolbox
        let auditDelivery = environment["STREAMSHADOWS_FAULT_AUDIT"] == "1"
        if auditDelivery && (!isolateStorage || duration != 120 || encoder != .hardwareVideoToolbox ||
                             environment["STREAMSHADOWS_CPU_RECORDING"] == "1") {
            return XCTFail("The audited cycle needs 120 seconds, two isolated receivers and hardware encoding")
        }
        let stamp = ISO8601DateFormatter().string(from: Date()).replacingOccurrences(of: ":", with: "")
        let folder = TestStorage.evidence.appendingPathComponent("ss-fault-soak-\(stamp)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let journal = try Journal(folder: folder)
        journal.log("start duration=\(Int(duration))s outputs=\(outputs) encoder=\(encoder.rawValue) folder=\(folder.path)")

        let suite = "FaultSoak-\(UUID())"
        let defaults = TestStorage.makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let vm = StreamViewModel(defaults: defaults, keychain: Keys(), serverKeychain: Keys(), browserKeychain: TestWidgetStore())
        guard let ffmpeg = vm.detectedFFmpegPath else { throw XCTSkip("FFmpeg required") }
        let alerts = SilentAlerts()
        vm.alerts = alerts
        vm.sourceMode = .slate
        vm.micAudioEnabled = false
        vm.systemAudioEnabled = false
        vm.slateBackground = .aurora
        vm.qualityPreset = .p720_30
        vm.encoderPreference = encoder
        vm.useCPUForRecording = environment["STREAMSHADOWS_CPU_RECORDING"] == "1"
        journal.log("local encoder " + vm.recordingEncoder.rawValue)
        vm.recordingFormat = .mkv
        vm.recordingDirectoryPath = folder.path
        // The app asks where to save by default; a headless run must never open that panel.
        vm.askRecordingLocationOnRecord = false
        vm.recordingCountdownEnabled = false
        vm.autoReconnectEnabled = true
        vm.reconnectWindow = .fiveMinutes

        // Receivers and the faulted path.
        let faultedReceiverPort = try freeLoopbackPort()
        let faultedFolder = folder.appendingPathComponent("faulted", isDirectory: true)
        try FileManager.default.createDirectory(at: faultedFolder, withIntermediateDirectories: true)
        let faultedReceiver = RestartingReceiver(ffmpeg: ffmpeg, url: "rtmp://127.0.0.1:\(faultedReceiverPort)/live/soak-key-1",
                                                 folder: faultedFolder)
        try faultedReceiver.start()
        var receivers = [faultedReceiver]
        defer { receivers.forEach { $0.stop() } }
        let proxy = try FaultProxy(forwardingTo: faultedReceiverPort)
        defer { proxy.stop() }
        let faulted = StreamDestinationConfig(platform: .youtube, isEnabled: true,
                                              ingestURL: "rtmp://127.0.0.1:\(proxy.port)/live", streamKey: "soak-key-1")
        vm.updateDestination(faulted)
        if outputs == 2 {
            let cleanPort = try freeLoopbackPort()
            let cleanFolder = folder.appendingPathComponent("clean", isDirectory: true)
            try FileManager.default.createDirectory(at: cleanFolder, withIntermediateDirectories: true)
            let clean = RestartingReceiver(ffmpeg: ffmpeg, url: "rtmp://127.0.0.1:\(cleanPort)/live/soak-key-2",
                                           folder: cleanFolder, isolateStorage: isolateStorage)
            try clean.start()
            receivers.append(clean)
            vm.updateDestination(StreamDestinationConfig(platform: .twitch, isEnabled: true,
                                                         ingestURL: "rtmp://127.0.0.1:\(cleanPort)/live", streamKey: "soak-key-2"))
        }
        for destination in vm.destinations where destination.isEnabled && ![.youtube, .twitch].contains(destination.platform) {
            var off = destination
            off.isEnabled = false
            vm.updateDestination(off)
        }
        vm.flushPendingDestinationSaves()
        let routes = vm.destinations.filter(\.isEnabled)
        guard routes.count == outputs, routes.allSatisfy({ destination in
            guard let url = URLComponents(string: destination.ingestURL) else { return false }
            return url.scheme == "rtmp" && url.host == "127.0.0.1" && url.port != nil && url.path == "/live" &&
                url.user == nil && url.password == nil && url.query == nil && url.fragment == nil
        }), vm.sourceMode == .slate, !vm.shouldCaptureMicrophone, !vm.systemAudioEnabled,
            vm.micAudioMuted, vm.systemAudioMuted, vm.layers.isEmpty else {
            return XCTFail("An isolated muted slate with loopback destinations is required")
        }
        if auditDelivery {
            journal.log("fixture muted-slate loopback 1280x720 fps=\(vm.qualityPreset.fps)")
        }

        // Observe every state change.
        var lastState = ""
        var reconnectStarts: [Double] = []
        var cleanRouteRestarts = 0
        var sinks: Set<AnyCancellable> = []
        vm.$streamState.sink { state in
            let text = "\(state)"
            guard text != lastState else { return }
            if case .reconnecting(let attempt, _) = state, attempt == 1 { reconnectStarts.append(journal.now) }
            lastState = text
            journal.log("state \(text)")
        }.store(in: &sinks)
        var lastRoutes: [StreamingPlatform: RouteState] = [:]
        // Keep the reason for each restart and any encoder change beside the states.
        vm.$logs.sink { lines in
            guard let line = lines.last, line.contains("Connection lost") || line.contains("uses x264") else { return }
            journal.log("log " + line)
        }.store(in: &sinks)
        vm.$statusBanner.sink { banner in
            if let banner { journal.log("banner \(banner)") }
        }.store(in: &sinks)
        vm.$routes.sink { routes in
            for (platform, state) in routes where lastRoutes[platform] != state {
                if platform == .twitch, lastRoutes[platform] == .sending { cleanRouteRestarts += 1 }
                journal.log("route \(platform.rawValue) \(state)")
            }
            lastRoutes = routes
        }.store(in: &sinks)

        vm.startMediaPipeline()
        vm.startRecording()
        func waitUntil(_ what: String, timeout: Double, _ condition: () -> Bool) async -> Double? {
            let begin = journal.now
            while !condition() {
                if journal.now - begin > timeout { journal.log("TIMEOUT waiting for \(what)"); return nil }
                try? await Task.sleep(for: .milliseconds(100))
            }
            return journal.now - begin
        }
        _ = await waitUntil("recording", timeout: 15) { vm.recordingState.isRecording }
        XCTAssertTrue(vm.recordingState.isRecording, vm.statusBanner ?? "recording did not start")
        vm.startStream()
        let firstLive = await waitUntil("first live", timeout: 30) { vm.streamState.isLive }
        XCTAssertNotNil(firstLive, "Stream never went live: \(vm.streamState)")

        let liveSince = journal.now
        // Observe received bytes alongside the publisher. A connected socket alone cannot show progress.
        func deliverySample(_ phase: String) {
            guard auditDelivery, let receiver = receivers[1].progress else { return }
            let counts = proxy.stats, applied = proxy.faults, drops = vm.streamer.videoDropCounts
            let latency = vm.streamer.currentPipelineLatencyMs ?? -1
            journal.log("delivery \(phase) bytes=\(receiver.received) pending=\(receiver.pending) " +
                        "peak=\(receiver.peak) gap_ms=\(receiver.longestReadIntervalMS) " +
                        "latency_ms=\(latency) connections=\(receivers[1].files.count) sent=\(vm.telemetry.framesSent) " +
                        "startup=\(drops.startup) encoder=\(drops.encoder) send=\(drops.send) " +
                        "audio=\(vm.streamer.droppedAudioBlocks) rec_video=\(vm.recorder.droppedVideoFrames) " +
                        "rec_audio=\(vm.recorder.droppedAudioBlocks) upstream=\(counts.forwarded) " +
                        "resets=\(counts.resets) accepted=\(counts.accepted) throttled=\(applied.throttled) " +
                        "stalled=\(applied.stalled) refused=\(applied.refused)")
        }
        // Sampling every 15 s.
        let audit = KeyAudit()
        let sampler = Task { @MainActor in
            while !Task.isCancelled {
                let me = ChildProcesses.usage(of: getpid()) ?? ChildProcesses.Usage()
                var encoders = ChildProcesses.Usage(), count = 0
                for child in ChildProcesses.ids() {
                    // Receivers are this fixture's own listeners and carry the key by design.
                    if let command = ChildProcesses.commandLine(of: child), !command.contains(" -listen 1 ") {
                        audit.inspected += 1
                        if command.contains("soak-key-") { audit.leaks.append(String(command.prefix(300))) }
                    }
                    guard let usage = ChildProcesses.usage(of: child) else { continue }
                    count += 1
                    encoders.rssMiB += usage.rssMiB
                    encoders.footprintMiB += usage.footprintMiB
                    encoders.cpuSeconds += usage.cpuSeconds
                }
                let recordingBytes = vm.recorder.inProgressURL.flatMap { try? LocalRecorder.recordingFileSize(at: $0) } ?? 0
                let state: String
                switch vm.streamState {
                case .live: state = "live"
                case .reconnecting: state = "reconnecting"
                default: state = "other"
                }
                let t = vm.telemetry
                // Recording drops are hidden by the constant-rate output, so count them here.
                let split = vm.streamer.videoDropCounts
                let row = String(format: "%.1f,%@,%.1f,%.1f,%.2f,%d,%.1f,%.1f,%.2f,%.1f,%.1f,%d,%d,%d,%.0f,%d,%d,%d,%@\n",
                                 journal.now, state, me.rssMiB, me.footprintMiB, me.cpuSeconds, count,
                                 encoders.rssMiB, encoders.footprintMiB, encoders.cpuSeconds,
                                 Double(recordingBytes) / 1_048_576, Double(proxy.stats.forwarded) / 1_048_576,
                                 t.framesSent, t.droppedFrames, t.liveBitrateKbps ?? -1, t.socketBacklogMs ?? -1,
                                 split.encoder, split.send, vm.recorder.droppedVideoFrames, vm.liveEncoder.rawValue)
                journal.metrics.write(Data(row.utf8))
                deliverySample("running")
                try? await Task.sleep(for: .seconds(15))
            }
        }
        defer { sampler.cancel() }

        // Fault cycle.
        var recoveries: [(String, Double?)] = []
        func recovered(after fault: String) async {
            let healthy: () -> Bool = {
                outputs == 1 ? vm.streamState.isLive : (vm.streamState.isLive && vm.routes[.youtube] == .sending)
            }
            let seconds = await waitUntil("recovery after \(fault)", timeout: 150, healthy)
            recoveries.append((fault, seconds))
            journal.log("recovered after \(fault) in \(seconds.map { String(format: "%.1f s", $0) } ?? "NEVER")")
            if seconds == nil, case .error = vm.streamState {
                // Keep the soak going so later faults are still measured.
                vm.dismissStreamError()
                vm.startStream()
                _ = await waitUntil("restart", timeout: 30) { vm.streamState.isLive }
            }
        }
        func hold(_ seconds: Double) async {
            let end = journal.now + seconds
            while journal.now < end { try? await Task.sleep(for: .milliseconds(200)) }
        }
        var giveUpMeasured: Double?
        var cycle = 0
        while journal.now < duration {
            cycle += 1
            journal.log("cycle \(cycle)")
            await hold(90)
            deliverySample("throttle-start")
            journal.log("fault throttle 120 KB/s for 45 s")
            proxy.set(.throttle(bytesPerSecond: 120_000))
            await hold(45)
            proxy.set(.pass)
            await recovered(after: "throttle")
            deliverySample("throttle-recovered")
            await hold(45)
            deliverySample("reset-start")
            journal.log("fault reset")
            proxy.resetAll()
            await hold(1)
            await recovered(after: "reset")
            deliverySample("reset-recovered")
            await hold(45)
            deliverySample("stall-start")
            journal.log("fault stall for 25 s")
            proxy.set(.stall)
            await hold(25)
            proxy.set(.pass)
            await recovered(after: "stall")
            deliverySample("stall-recovered")
            await hold(45)
            deliverySample("refuse-start")
            journal.log("fault refuse for 40 s")
            proxy.set(.refuse)
            proxy.resetAll()
            await hold(40)
            proxy.set(.pass)
            await recovered(after: "refuse")
            deliverySample("refuse-recovered")
            if giveUpMeasured == nil && journal.now < duration - 240 {
                // Restart with a one-minute window and refuse for longer than it.
                journal.log("give-up check: window 1 minute, refuse for 150 s")
                vm.stopStream()
                _ = await waitUntil("idle", timeout: 20) { !vm.streamState.isActive }
                vm.reconnectWindow = .oneMinute
                vm.startStream()
                _ = await waitUntil("live", timeout: 30) { vm.streamState.isLive }
                await hold(5)
                let failedAt = journal.now
                proxy.set(.refuse)
                proxy.resetAll()
                if outputs == 1 {
                    _ = await waitUntil("give-up", timeout: 150) { !vm.streamState.isActive }
                    let firstReconnect = reconnectStarts.last(where: { $0 >= failedAt }) ?? failedAt
                    giveUpMeasured = journal.now - firstReconnect
                    journal.log(String(format: "gave up %.1f s after the first reconnect (fault at +%.1f s), state %@",
                                       giveUpMeasured ?? -1, firstReconnect - failedAt, "\(vm.streamState)"))
                    XCTAssertTrue(vm.streamDropped, "A dropped stream is marked as dropped")
                } else {
                    _ = await waitUntil("route give-up", timeout: 150) { vm.routes[.youtube] == .disconnected }
                    giveUpMeasured = journal.now - failedAt
                    journal.log(String(format: "route disconnected %.1f s after the fault; stream %@",
                                       giveUpMeasured ?? -1, "\(vm.streamState)"))
                    XCTAssertTrue(vm.streamState.isLive, "The clean output keeps the stream live")
                }
                await hold(max(0, 150 - (journal.now - failedAt)))
                proxy.set(.pass)
                vm.reconnectWindow = .fiveMinutes
                if outputs == 1 {
                    vm.dismissStreamError()
                    vm.stopStream()
                    _ = await waitUntil("idle", timeout: 20) { !vm.streamState.isActive }
                    vm.startStream()
                } else {
                    vm.setRoute(.youtube, enabled: false)
                    try? await Task.sleep(for: .milliseconds(300))
                    vm.setRoute(.youtube, enabled: true)
                }
                await recovered(after: "give-up restart")
            }
        }

        if auditDelivery {
            // Hold the final route long enough to inspect actual media after the last reconnect.
            // All four recovery times were measured before this separate observation.
            await hold(3)
            deliverySample("finish")
            XCTAssertEqual(receivers[1].files.count, 1, "The unaffected receiver reopened while live")
            XCTAssertGreaterThan(proxy.faults.throttled, 0)
            XCTAssertGreaterThan(proxy.faults.stalled, 0)
            XCTAssertGreaterThan(proxy.faults.refused, 0)
        }

        // Finish: stop streaming, finalize the recording, then inspect everything.
        sampler.cancel()
        let liveInterval = journal.now - liveSince
        journal.log("stopping live encoder \(vm.liveEncoder.rawValue) recording drops \(vm.recorder.droppedVideoFrames)")
        journal.log("recording audio blocks dropped \(vm.recorder.droppedAudioBlocks)")
        vm.stopStream()
        _ = await waitUntil("stream stop", timeout: 20) { !vm.streamState.isActive }
        vm.stopRecording()
        _ = await waitUntil("recording finalize", timeout: 120) { vm.recordingState == .idle }
        let recording = vm.lastRecordingURL
        receivers.forEach { $0.stop() }
        await vm.shutdown()
        if isolateStorage {
            let samples = receivers[1].finishCaptures()
            XCTAssertEqual(samples.count, receivers[1].files.count)
            XCTAssertGreaterThan(samples.reduce(0) { $0 + $1.received }, 0)
            for (sample, file) in zip(samples, receivers[1].files) {
                journal.log("receiver \(file.lastPathComponent) bytes=\(sample.received) peak=\(sample.peak) read_gap_ms=\(sample.longestReadIntervalMS) write_ms=\(sample.longestWriteMS)")
                XCTAssertNil(sample.failure)
                XCTAssertEqual(sample.pending, 0)
                XCTAssertEqual(sample.received, sample.written)
                XCTAssertEqual(try file.resourceValues(forKeys: [.fileSizeKey]).fileSize, sample.received)
                XCTAssertLessThanOrEqual(sample.longestReadIntervalMS, 500, "The live receiver stopped delivering bytes")
            }
        }
        journal.log("alerts posted: \(alerts.posted.count) \(alerts.posted.map { "\($0)" }.joined(separator: " | "))")

        // Keys stay in the (fake) Keychain: not in child arguments, preferences or anything shown.
        let preferences = "\(defaults.persistentDomain(forName: suite) ?? [:])"
        let shown = (try? String(contentsOf: folder.appendingPathComponent("soak-events.log"), encoding: .utf8)) ?? ""
        journal.log("key audit: \(audit.inspected) child command lines inspected, \(audit.leaks.count) leaks; preferences \(preferences.count) chars")
        XCTAssertGreaterThan(audit.inspected, 0, "No publisher command line was inspected")
        XCTAssertTrue(audit.leaks.isEmpty, "Stream key in a child command line: \(audit.leaks.prefix(2))")
        XCTAssertFalse(preferences.contains("soak-key-"), "Stream key in preferences")
        XCTAssertFalse(shown.contains("soak-key-"), "Stream key in a state, route, banner or alert")

        // Recovery summary.
        let failed = recoveries.filter { $0.1 == nil }
        let times = recoveries.compactMap(\.1).sorted()
        let p50 = times.isEmpty ? 0 : times[times.count / 2]
        let worst = times.last ?? 0
        journal.log(String(format: "recoveries=%d failed=%d median=%.1f s worst=%.1f s clean-route restarts=%d give-up=%.1f s",
                           recoveries.count, failed.count, p50, worst, cleanRouteRestarts, giveUpMeasured ?? -1))
        XCTAssertTrue(failed.isEmpty, "Never recovered after: \(failed.map(\.0))")
        if outputs == 2 { XCTAssertEqual(cleanRouteRestarts, 0, "The clean destination restarted") }
        if let giveUpMeasured {
            if outputs == 1 {
                // The last attempt starts at the deadline; allow it to time out.
                XCTAssertGreaterThanOrEqual(giveUpMeasured, 59, "Gave up before the one-minute window")
                XCTAssertLessThanOrEqual(giveUpMeasured, 60 + 20, "Gave up long after the one-minute window")
            } else {
                XCTAssertGreaterThanOrEqual(giveUpMeasured, 59)
                XCTAssertLessThanOrEqual(giveUpMeasured, 60 + 20)
            }
        }

        // Recording integrity: decodes cleanly, covers the session, A/V ends agree.
        let take = try XCTUnwrap(recording, "No finalized recording")
        let probe = Process(), pipe = Pipe()
        probe.executableURL = URL(fileURLWithPath: (ffmpeg as NSString).deletingLastPathComponent + "/ffprobe")
        probe.arguments = ["-v", "error", "-count_packets", "-show_entries",
                           "stream=codec_type,nb_read_packets:format=duration", "-of", "json", take.path]
        probe.standardOutput = pipe
        try probe.run()
        let probed = pipe.fileHandleForReading.readDataToEndOfFile()
        probe.waitUntilExit()
        XCTAssertEqual(probe.terminationStatus, 0, "Recording probe failed")
        journal.log("recording probe \(String(decoding: probed, as: UTF8.self).replacingOccurrences(of: "\n", with: " "))")
        let decode = Process(), errors = Pipe()
        decode.executableURL = URL(fileURLWithPath: ffmpeg)
        decode.arguments = ["-v", "error", "-i", take.path, "-map", "0:v:0", "-map", "0:a:0", "-f", "null", "-"]
        decode.standardError = errors
        try decode.run()
        let decodeErrors = String(decoding: errors.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        decode.waitUntilExit()
        journal.log("recording decode exit=\(decode.terminationStatus) errors=\(decodeErrors.split(separator: "\n").count)")
        XCTAssertEqual(decode.terminationStatus, 0)
        XCTAssertTrue(decodeErrors.isEmpty, String(decodeErrors.prefix(2000)))
        let ffprobe = try XCTUnwrap(probe.executableURL)
        let recorded = try delivery(take, ffprobe: ffprobe)
        XCTAssertTrue(recorded.continuous(at: 30), "The recording contains an unexpected gap")
        XCTAssertGreaterThan(recorded.last ?? 0, liveInterval * 0.95, "The recording ended early")
        for (index, receiver) in receivers.enumerated() {
            let segments = receiver.files.filter { (try? $0.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0) ?? 0 > 0 }
            journal.log("receiver segments with media: \(segments.count) of \(receiver.files.count)")
            guard index == 1 else { continue }
            var delivered = 0
            for file in segments {
                let result = try delivery(file, ffprobe: ffprobe)
                delivered += result.frames
                journal.log(String(format: "clean frames=%d end=%.3f longest gap=%.3f",
                                   result.frames, result.last ?? 0, result.longestGap))
                XCTAssertLessThanOrEqual(result.longestGap, 0.5, "The clean receiver stalled for over 500 ms")
                XCTAssertTrue(result.meetsFrameRate(30), "The clean segment delivered less than 95% of its target rate")
            }
            XCTAssertGreaterThanOrEqual(Double(delivered), liveInterval * 30 * 0.95,
                                        "The receiver missed more than 5% of the expected video")
        }
        journal.log("done")
        try? journal.events.close()
        try? journal.metrics.close()
    }
}
