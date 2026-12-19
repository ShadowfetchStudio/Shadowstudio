import XCTest
@preconcurrency import AVFoundation
import ScreenCaptureKit
@testable import SnapShadows

final class RecordingTests: XCTestCase {
    func testWriterProgressRequiresNeitherBytesNorTimeToAdvanceForTwelveSeconds() {
        let origin = SuspendingClock.now
        var monitor = AudioProgressMonitor()
        var status = RecordingStatus()
        XCTAssertFalse(monitor.observe(status, at: origin))
        XCTAssertFalse(monitor.observe(status, at: origin.advanced(by: .milliseconds(11999))))
        XCTAssertTrue(monitor.observe(status, at: origin.advanced(by: .seconds(12))))
        status.elapsed = 5
        XCTAssertFalse(monitor.observe(status, at: origin.advanced(by: .seconds(13))))
        status.elapsed = 0
        XCTAssertTrue(monitor.observe(status, at: origin.advanced(by: .seconds(25))))
        status.bytes = 1
        XCTAssertFalse(monitor.observe(status, at: origin.advanced(by: .seconds(26))))
    }

    func testServiceSilenceRefreshesOnlyOnceBeforePreservingFootage() {
        var silence = CaptureSilence()
        XCTAssertEqual(silence.action(age: .nan, since: .zero), .wait)
        XCTAssertEqual(silence.action(age: 1.99, since: .zero), .wait)
        XCTAssertEqual(silence.action(age: 2, since: .zero), .refresh)
        XCTAssertEqual(silence.action(age: 5.9, since: .zero), .wakeWindow)
        XCTAssertEqual(silence.action(age: 6, since: .zero), .wakeWindow)
        XCTAssertEqual(silence.action(age: 6.249, since: .zero), .wakeWindow)
        XCTAssertEqual(silence.action(age: 6.25, since: .zero), .finish)
    }

    func testResumedCaptureWinsOverALateWatchdog() {
        var silence = CaptureSilence()
        // Reproduce a 6.12 second pause when the watchdog wakes just
        // before the first new frame. Never stop on that single reading.
        let resumed = CMTime(value: 612, timescale: 100)
        XCTAssertEqual(silence.action(age: 6.11, since: .zero), .wakeWindow)
        XCTAssertEqual(silence.action(age: 0.02, since: resumed), .wait)
        XCTAssertEqual(silence.action(age: 2, since: resumed), .refresh)
        XCTAssertEqual(silence.action(age: 6.5, since: resumed), .wakeWindow)
        // Even if the next check itself runs late, a new heartbeat
        // cancels the old deadline. An actual outage is still bounded.
        let next = CMTime(value: 13, timescale: 1)
        XCTAssertEqual(silence.action(age: 9, since: next), .wakeWindow)
        XCTAssertEqual(silence.action(age: 9.25, since: next), .finish)
    }

    func testWindowRecoveryOnlyDuringAnObservedStall() {
        var policy = WindowRecovery()
        for age in [0.01, 0.06, 0.084, .nan, -.infinity] {
            XCTAssertFalse(policy.request(now: 100, age: age, still: false))
        }
        XCTAssertTrue(policy.request(now: 100, age: 0.13, still: false))
        XCTAssertTrue(policy.needsFrame)
        XCTAssertTrue(policy.request(now: 101.9, age: 0.02, still: false))
        XCTAssertFalse(policy.needsFrame, "Stop full-size requests as soon as stream delivery resumes")
        XCTAssertFalse(policy.request(now: 102, age: 0.02, still: false))
        XCTAssertFalse(policy.active, "Keep normal delivery free of extra redraw requests")
        XCTAssertTrue(policy.request(now: 102.2, age: 0.14, still: false))
        XCTAssertTrue(policy.request(now: 105, age: 0.02, still: false))
        XCTAssertFalse(policy.request(now: 106, age: 0.03, still: true))
        XCTAssertFalse(policy.active)
        XCTAssertFalse(policy.request(now: 109, age: 0.22, still: true))
        XCTAssertFalse(policy.request(now: 112, age: 2.1, still: false), "The normal disconnect watchdog takes over")
    }

    func testRecoveryUsesFreshFramesOnlyAndDoesNotMaskADisconnect() throws {
        let (sink, folder) = try makeSink()
        defer { finishAndRemove(sink, folder) }
        let stream = SCStream(filter: SCContentFilter(), configuration: SCStreamConfiguration(), delegate: nil)
        let other = SCStream(filter: SCContentFilter(), configuration: SCStreamConfiguration(), delegate: nil)
        var time = CMClockGetTime(CMClockGetHostTimeClock()).seconds - 0.2
        try deliver(4, .complete, to: sink, from: stream, time: &time)
        let heartbeat = try XCTUnwrap(sink.heartbeat(for: stream))
        func offer(_ age: Double, delay: Double = 0, from sender: SCStream? = nil) throws -> Bool {
            let now = heartbeat + CMTime(seconds: age, preferredTimescale: 600)
            let frame = try Self.callback(.complete, at: now.seconds - delay)
            return sink.queue.sync { sink.offerSnapshot(frame, from: ObjectIdentifier(sender ?? stream), now: now) }
        }
        XCTAssertFalse(try offer(0.02), "Ordinary delivery has priority")
        XCTAssertFalse(try offer(0.2, from: other))
        XCTAssertFalse(try offer(0.3, delay: 0.18))
        XCTAssertFalse(try offer(0.3, delay: -0.1))
        XCTAssertTrue(try offer(0.3, delay: 0.01))
        XCTAssertFalse(try offer(0.3, delay: 0.01), "The same time cannot be used twice")
        XCTAssertEqual(sink.heartbeat(for: stream), heartbeat)
        XCTAssertFalse(try offer(2.1), "Respect the service watchdog")
        try deliver(1, .suspended, to: sink, from: stream, time: &time)
        XCTAssertFalse(try offer(0.4))
        try deliver(1, .blank, to: sink, from: stream, time: &time)
        XCTAssertFalse(try offer(0.5))
        time = heartbeat.seconds + 0.6
        try deliver(1, .complete, to: sink, from: stream, time: &time)
        sink.disconnected(ObjectIdentifier(stream))
        XCTAssertFalse(try offer(0.9))
    }

    func testIsolatedFramesDoNotHideASevereInterruption() {
        var cadence = FrameCadence()
        for i in 0..<10 { cadence.accept(Double(i) / 60) }
        cadence.accept(1.14)
        cadence.accept(5.14)
        XCTAssertFalse(cadence.possibleGap)
        for i in 1...6 { cadence.accept(5.14 + Double(i) / 60) }
        XCTAssertTrue(cadence.possibleGap)
    }

    func testBlankWindowCannotTriggerRedraw() throws {
        let (sink, folder) = try makeSink()
        defer { finishAndRemove(sink, folder) }
        let stream = SCStream(filter: SCContentFilter(), configuration: SCStreamConfiguration(), delegate: nil)
        var time = 0.0
        try deliver(8, .complete, to: sink, from: stream, time: &time)
        XCTAssertNotNil(sink.heartbeat(for: stream))
        try deliver(1, .blank, to: sink, from: stream, time: &time)
        XCTAssertNil(sink.heartbeat(for: stream))
        try deliver(4, .complete, to: sink, from: stream, time: &time)
        XCTAssertNotNil(sink.heartbeat(for: stream))
    }

    func testPacerKeepsTheChosenRateOnFasterOrEqualRefreshRates() {
        func admitted(fps: Int, refresh: Double, seconds: Double = 10, jitter: Double = 0) -> Int {
            var pacer = FramePacer(fps: fps)
            var count = 0
            var index = 0.0
            while index / refresh < seconds {
                let wobble = jitter * (index.truncatingRemainder(dividingBy: 2) == 0 ? 1 : -1)
                if pacer.admit(100 + index / refresh + wobble) { count += 1 }
                index += 1
            }
            return count
        }
        XCTAssertEqual(admitted(fps: 60, refresh: 100), 600, accuracy: 1)
        XCTAssertEqual(admitted(fps: 30, refresh: 100), 300, accuracy: 1)
        XCTAssertEqual(admitted(fps: 60, refresh: 120), 600, accuracy: 1)
        XCTAssertEqual(admitted(fps: 60, refresh: 60, jitter: 0.0015), 600, accuracy: 1)
        XCTAssertEqual(admitted(fps: 30, refresh: 60, jitter: 0.0015), 300, accuracy: 1)
        XCTAssertEqual(admitted(fps: 60, refresh: 50), 500, accuracy: 1, "A slower display keeps every refresh")

        XCTAssertEqual(CaptureMovieSink.requestInterval(fps: 60), CMTime(value: 1, timescale: 120))
        XCTAssertEqual(CaptureMovieSink.requestInterval(fps: 30), CMTime(value: 1, timescale: 30))
        // ScreenCaptureKit's 30 fps limit gives 30 and 40 ms steps on 100 Hz. The pacer must keep them all.
        var steady = FramePacer(fps: 30)
        var time = 0.0
        for index in 0..<300 {
            XCTAssertTrue(steady.admit(time), "frame \(index)")
            time += index % 3 == 0 ? 0.03 : 0.04
        }

        var pacer = FramePacer(fps: 60)
        XCTAssertTrue(pacer.admit(1))
        XCTAssertFalse(pacer.admit(.nan))
        XCTAssertTrue(pacer.admit(5), "After a still pause the next change is written at once")
        XCTAssertFalse(pacer.admit(5.005))
        XCTAssertTrue(pacer.admit(5 + 1.0 / 60))
    }

    func testCadenceRequiresMotionOnBothSidesOfAPause() {
        var cadence = FrameCadence()
        for i in 0...8 { cadence.accept(Double(i) / 30) }
        for time in [Double.nan, 0, 0.1, 3, 3.01] { cadence.accept(time) }
        XCTAssertFalse(cadence.possibleGap)
        for i in 1...8 { cadence.accept(3 + Double(i) / 30) }
        XCTAssertTrue(cadence.possibleGap)
        var still = FrameCadence()
        for time in [0.0, 1, 5, 12, 13, 13.01, 13.02, 13.03, 13.04, 13.05] { still.accept(time) }
        XCTAssertFalse(still.possibleGap)
    }

    func testServiceSilenceInsideAnIdlePauseIsStillAGap() {
        var cadence = FrameCadence()
        for i in 0...8 { cadence.accept(Double(i) / 30) }
        for i in 1...30 { cadence.idle(8.0 / 30 + Double(i) / 30) } // One second of idle callbacks.
        for time in [Double.nan, -1, 0.1] { cadence.idle(time) }     // Ignored: invalid or before the last frame.
        for i in 0...8 { cadence.accept(2.5 + Double(i) / 30) }      // Then 1.2 s with no callback at all.
        XCTAssertTrue(cadence.possibleGap)
        var paused = FrameCadence()
        for i in 0...8 { paused.accept(Double(i) / 30) }
        for i in 1...60 { paused.idle(8.0 / 30 + Double(i) / 30) }
        for i in 1...9 { paused.accept(8.0 / 30 + 2 + Double(i) / 30) }
        XCTAssertFalse(paused.possibleGap)
    }

    /// ScreenCaptureKit keeps sending idle callbacks without an image while a
    /// window is still (28.5 per second over a measured 30-second still phase).
    /// It also refreshed one complete frame about a second into each still
    /// phase, so a short deliberate pause is the case a gap check must accept.
    func testIdleCallbacksDuringAStillPauseAreNotAGap() throws {
        let (sink, folder) = try makeSink()
        defer { finishAndRemove(sink, folder) }
        let stream = SCStream(filter: SCContentFilter(), configuration: SCStreamConfiguration(), delegate: nil)
        var time = 0.0
        try deliver(9, .complete, to: sink, from: stream, time: &time)
        try deliver(24, .idle, to: sink, from: stream, time: &time) // 0.8 s still
        try deliver(9, .complete, to: sink, from: stream, time: &time)
        XCTAssertFalse(sink.possibleGap, "A still window that kept reporting idle frames was flagged as a gap")
    }

    /// The same motion with the service silent for 0.8 seconds must still warn.
    func testServiceSilenceBetweenMovingStretchesIsAGap() throws {
        let (sink, folder) = try makeSink()
        defer { finishAndRemove(sink, folder) }
        let stream = SCStream(filter: SCContentFilter(), configuration: SCStreamConfiguration(), delegate: nil)
        var time = 0.0
        try deliver(9, .complete, to: sink, from: stream, time: &time)
        time += 0.8
        try deliver(9, .complete, to: sink, from: stream, time: &time)
        XCTAssertTrue(sink.possibleGap)
    }

    /// Hiding or minimizing a recorded window makes ScreenCaptureKit send one suspended
    /// status and then no callbacks at all until the window returns (measured: 5 s of
    /// silence after one status 3). That silence is not a stalled service.
    func testSuspendedSourceSilenceIsNotACaptureStall() throws {
        let (sink, folder) = try makeSink()
        defer { finishAndRemove(sink, folder) }
        let stream = SCStream(filter: SCContentFilter(), configuration: SCStreamConfiguration(), delegate: nil)
        var time = 0.0
        try deliver(9, .complete, to: sink, from: stream, time: &time)
        XCTAssertNotNil(sink.heartbeat(for: stream))
        try deliver(1, .suspended, to: sink, from: stream, time: &time)
        XCTAssertNil(sink.heartbeat(for: stream), "A suspended source was timed as a stall and would end the recording")
        XCTAssertTrue(sink.status.picturePaused)
        XCTAssertNotNil(sink.status.warning)
        time += 5
        try deliver(3, .idle, to: sink, from: stream, time: &time)
        XCTAssertNil(sink.status.warning)
        XCTAssertNotNil(sink.heartbeat(for: stream), "Callbacks after the window returns must restart the stall check")
    }

    func testSustainedPauseIsReportedEvenWhenStoppedWhileHidden() async throws {
        let (sink, folder) = try makeSink()
        defer { finishAndRemove(sink, folder) }
        let stream = SCStream(filter: SCContentFilter(), configuration: SCStreamConfiguration(), delegate: nil)
        var time = CMClockGetTime(CMClockGetHostTimeClock()).seconds - 0.3
        try deliver(6, .complete, to: sink, from: stream, time: &time)
        try deliver(1, .blank, to: sink, from: stream, time: &time)
        try await Task.sleep(for: .milliseconds(550))
        try deliver(1, .blank, to: sink, from: stream, time: &time)
        XCTAssertTrue(sink.sourcePaused)
        XCTAssertTrue(sink.possibleGap)
        XCTAssertTrue(sink.status.picturePaused)
        let result = await withCheckedContinuation { done in sink.finish { done.resume(returning: $0) } }
        try result.get()
        XCTAssertTrue(sink.sourcePaused)
    }

    private static func audioPacket(frame: Int, tone: Bool) throws -> CMSampleBuffer {
        let format = try XCTUnwrap(AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 48_000,
                                                 channels: 2, interleaved: true))
        // One 60 Hz period of stereo PCM. Synthetic blocks never reach an audio device.
        let samples = (0..<1600).map { i -> Float in
            tone ? 0.4 * sin(2 * Float.pi * Float(i / 2) / 48) : 0
        }
        let length = samples.count * MemoryLayout<Float>.size
        var block: CMBlockBuffer?
        XCTAssertEqual(CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: length,
            blockAllocator: nil, customBlockSource: nil, offsetToData: 0, dataLength: length,
            flags: 0, blockBufferOut: &block), noErr)
        let data = try XCTUnwrap(block)
        XCTAssertEqual(samples.withUnsafeBytes {
            CMBlockBufferReplaceDataBytes(with: $0.baseAddress!, blockBuffer: data,
                                          offsetIntoDestination: 0, dataLength: length)
        }, noErr)
        var sample: CMSampleBuffer?
        XCTAssertEqual(CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: nil, dataBuffer: data,
            formatDescription: format.formatDescription, sampleCount: 800,
            presentationTimeStamp: CMTime(value: CMTimeValue(frame), timescale: 60),
            packetDescriptions: nil, sampleBufferOut: &sample), noErr)
        return try XCTUnwrap(sample)
    }

    @MainActor
    func testSystemAudioKeepsCaptureTimeAndIgnoresStaleStream() async throws {
        let folder = try TestFolder.make()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("sync.mov")
        let size = PixelSize(width: 320, height: 240)
        let sink = try CaptureMovieSink(url: url, size: size, fps: 60, systemAudio: true, started: {},
                                        failed: { XCTFail($0.localizedDescription) })
        let source = SCStream(filter: SCContentFilter(), configuration: SCStreamConfiguration(), delegate: nil)
        let stale = SCStream(filter: SCContentFilter(), configuration: SCStreamConfiguration(), delegate: nil)
        for i in 0..<120 {
            let picture = try Self.callback(.complete, at: Double(i) / 60)
            let sound = try Self.audioPacket(frame: i, tone: (30..<75).contains(i))
            let unwanted = try Self.audioPacket(frame: i, tone: true)
            sink.queue.sync {
                sink.stream(source, didOutputSampleBuffer: picture, of: .screen)
                sink.stream(stale, didOutputSampleBuffer: unwanted, of: .audio)
                sink.stream(source, didOutputSampleBuffer: sound, of: .audio)
                sink.stream(source, didOutputSampleBuffer: unwanted, of: .audio)
            }
            try await Task.sleep(for: .milliseconds(12))
        }
        sink.disconnected(ObjectIdentifier(source), at: CMTime(value: 2, timescale: 1))
        let result = await withCheckedContinuation { continuation in
            sink.finish { continuation.resume(returning: $0) }
        }
        try result.get()
        XCTAssertFalse(sink.possibleAudioGap)
        let info = try await MovieInspector.inspect(url, expected: size, expectsAudio: true)
        XCTAssertEqual(info.audioTracks, 1)
        XCTAssertEqual(info.duration, 2, accuracy: 0.04)
        let movie = AVURLAsset(url: url)
        let tracks = try await movie.loadTracks(withMediaType: .audio)
        let track = try XCTUnwrap(tracks.first)
        let reader = try AVAssetReader(asset: movie)
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
            AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 48_000, AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsNonInterleaved: false
        ])
        reader.add(output)
        XCTAssertTrue(reader.startReading())
        var start: Double?, end: Double?
        while let sample = output.copyNextSampleBuffer() {
            let data = try XCTUnwrap(sample.dataBuffer)
            var pcm = [Int16](repeating: 0, count: sample.numSamples)
            XCTAssertEqual(CMBlockBufferCopyDataBytes(data, atOffset: 0, dataLength: pcm.count * 2, destination: &pcm), noErr)
            for i in pcm.indices where abs(Int(pcm[i])) > 2_000 {
                let time = sample.presentationTimeStamp.seconds + Double(i) / 48_000
                if start == nil { start = time }
                end = time
            }
        }
        XCTAssertEqual(reader.status, .completed)
        print("AAC marker start=\(start ?? -1) end=\(end ?? -1)")
        XCTAssertEqual(try XCTUnwrap(start), 0.5, accuracy: 1.0 / 60)
        XCTAssertEqual(try XCTUnwrap(end), 1.25, accuracy: 1.0 / 60)
    }

    func testSystemAudioReportsMissingSamples() throws {
        let folder = try TestFolder.make()
        let sink = try CaptureMovieSink(url: folder.appending(path: "gap.mov"), size: .init(width: 320, height: 240),
                                        fps: 60, systemAudio: true, started: {}, failed: { XCTFail($0.localizedDescription) })
        defer { finishAndRemove(sink, folder) }
        let source = SCStream(filter: SCContentFilter(), configuration: SCStreamConfiguration(), delegate: nil)
        let picture = try Self.callback(.complete, at: 0)
        let late = try Self.audioPacket(frame: 15, tone: false)
        sink.queue.sync {
            sink.stream(source, didOutputSampleBuffer: picture, of: .screen)
            sink.stream(source, didOutputSampleBuffer: late, of: .audio)
        }
        XCTAssertTrue(sink.possibleAudioGap)
    }

    private func makeSink() throws -> (CaptureMovieSink, URL) {
        let folder = try TestFolder.make()
        let sink = try CaptureMovieSink(url: folder.appendingPathComponent("cadence.mov"),
                                       size: .init(width: 320, height: 240), fps: 30, started: {},
                                       failed: { error in XCTFail(error.localizedDescription) })
        return (sink, folder)
    }

    private func finishAndRemove(_ sink: CaptureMovieSink, _ folder: URL) {
        sink.closePreservingMedia()
        sink.queue.sync {}
        try? FileManager.default.removeItem(at: folder)
    }

    /// Feed generated callbacks through the sink's real stream entry point, shaped
    /// like ScreenCaptureKit's: complete frames carry an image, idle ones do not.
    private func deliver(_ count: Int, _ status: SCFrameStatus, to sink: CaptureMovieSink, from stream: SCStream,
                         time: inout Double) throws {
        for _ in 0..<count {
            time += 1.0 / 30
            let sample = try Self.callback(status, at: time)
            sink.queue.sync { sink.stream(stream, didOutputSampleBuffer: sample, of: .screen) }
            // Match the 30 fps sink. At 200 fps the encoder can drop the entire
            // recovery burst, hiding the simulated pause from the cadence check.
            usleep(33_333)
        }
    }

    private static func callback(_ status: SCFrameStatus, at seconds: Double) throws -> CMSampleBuffer {
        var timing = CMSampleTimingInfo(duration: CMTime(value: 1, timescale: 30),
                                        presentationTimeStamp: CMTime(seconds: seconds, preferredTimescale: 600),
                                        decodeTimeStamp: .invalid)
        var sample: CMSampleBuffer?
        if status == .complete {
            var buffer: CVPixelBuffer?
            XCTAssertEqual(CVPixelBufferCreate(nil, 320, 240, kCVPixelFormatType_32BGRA, nil, &buffer), kCVReturnSuccess)
            let image = try XCTUnwrap(buffer)
            CVPixelBufferLockBaseAddress(image, [])
            memset(CVPixelBufferGetBaseAddress(image), 0, CVPixelBufferGetDataSize(image))
            CVPixelBufferUnlockBaseAddress(image, [])
            var description: CMVideoFormatDescription?
            XCTAssertEqual(CMVideoFormatDescriptionCreateForImageBuffer(allocator: nil, imageBuffer: image,
                                                                        formatDescriptionOut: &description), noErr)
            XCTAssertEqual(CMSampleBufferCreateReadyWithImageBuffer(allocator: nil, imageBuffer: image,
                formatDescription: try XCTUnwrap(description), sampleTiming: &timing, sampleBufferOut: &sample), noErr)
        } else {
            XCTAssertEqual(CMSampleBufferCreate(allocator: nil, dataBuffer: nil, dataReady: true,
                makeDataReadyCallback: nil, refcon: nil, formatDescription: nil, sampleCount: 1,
                sampleTimingEntryCount: 1, sampleTimingArray: &timing, sampleSizeEntryCount: 0,
                sampleSizeArray: nil, sampleBufferOut: &sample), noErr)
        }
        let result = try XCTUnwrap(sample)
        let attachments = try XCTUnwrap(CMSampleBufferGetSampleAttachmentsArray(result, createIfNecessary: true))
        let first = unsafeBitCast(CFArrayGetValueAtIndex(attachments, 0), to: CFMutableDictionary.self)
        CFDictionarySetValue(first, Unmanaged.passUnretained(SCStreamFrameInfo.status.rawValue as CFString).toOpaque(),
                             Unmanaged.passUnretained(NSNumber(value: status.rawValue)).toOpaque())
        return result
    }

    @MainActor
    func testSilentWriterWithoutAFrameNeverReportsSuccess() async throws {
        let folder = try TestFolder.make()
        defer { try? FileManager.default.removeItem(at: folder) }
        let sink = try CaptureMovieSink(url: folder.appendingPathComponent("empty.mov"),
            size: .init(width: 320, height: 240), fps: 30,
            started: { XCTFail("No frames arrived") }, failed: { _ in XCTFail("Unexpected stream callback") })
        let result = await withCheckedContinuation { continuation in
            sink.finish { continuation.resume(returning: $0) }
        }
        XCTAssertThrowsError(try result.get())
        XCTAssertEqual(sink.status.bytes, 0)
        sink.closePreservingMedia()
        sink.queue.sync {}
    }

    @MainActor
    func testTimeoutCleanupPreservesDecodableStagingFile() async throws {
        let folder = try TestFolder.make()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("timeout.partial.mov")
        let size = PixelSize(width: 320, height: 240)
        let sink = try CaptureMovieSink(url: url, size: size, fps: 30, started: {},
                                       failed: { error in XCTFail(error.localizedDescription) })
        try appendFixture(to: sink)
        sink.closePreservingMedia()
        sink.closePreservingMedia()
        sink.queue.sync {}
        for _ in 0..<100 {
            if (try? await MovieInspector.inspect(url, expected: size, expectsAudio: false)) != nil { return }
            try await Task.sleep(for: .milliseconds(50))
        }
        XCTFail("Timed-out frames must remain decodable for recovery")
    }

    private func appendFixture(to sink: CaptureMovieSink) throws {
        try sink.queue.sync {
            var buffer: CVPixelBuffer?
            let created = CVPixelBufferCreate(nil, 320, 240, kCVPixelFormatType_32BGRA, nil, &buffer)
            XCTAssertEqual(created, kCVReturnSuccess)
            let image = try XCTUnwrap(buffer)
            CVPixelBufferLockBaseAddress(image, [])
            memset(CVPixelBufferGetBaseAddress(image), 0, CVPixelBufferGetDataSize(image))
            CVPixelBufferUnlockBaseAddress(image, [])
            var description: CMVideoFormatDescription?
            let described = CMVideoFormatDescriptionCreateForImageBuffer(allocator: nil, imageBuffer: image,
                                                                        formatDescriptionOut: &description)
            XCTAssertEqual(described, noErr)
            var timing = CMSampleTimingInfo(duration: CMTime(value: 1, timescale: 30),
                                            presentationTimeStamp: .zero, decodeTimeStamp: .invalid)
            var sample: CMSampleBuffer?
            let ready = CMSampleBufferCreateReadyWithImageBuffer(allocator: nil, imageBuffer: image,
                formatDescription: try XCTUnwrap(description), sampleTiming: &timing, sampleBufferOut: &sample)
            XCTAssertEqual(ready, noErr)
            let frame = try XCTUnwrap(sample)
            sink.appendFrame(frame)
            sink.appendFrame(frame) // A duplicate timestamp must not poison the writer.
        }
    }

    @MainActor
    func testDisconnectDoesNotExtendStillFrameThroughFailedRestart() async throws {
        let folder = try TestFolder.make()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("interrupted.mov")
        let size = PixelSize(width: 320, height: 240)
        let sink = try CaptureMovieSink(url: url, size: size, fps: 30, started: {},
                                       failed: { error in XCTFail(error.localizedDescription) })
        try appendFixture(to: sink)
        sink.disconnected(ObjectIdentifier(sink), at: CMTime(value: 2, timescale: 1))
        let result = await withCheckedContinuation { continuation in
            sink.finish { continuation.resume(returning: $0) }
        }
        try result.get()
        let movie = try await MovieInspector.inspect(url, expected: size, expectsAudio: false)
        XCTAssertEqual(movie.duration, 2, accuracy: 0.05)
    }

    func testOnlyOneReconnectForAnActiveConnectionInterruption() {
        func error(_ code: SCStreamError.Code) -> NSError {
            NSError(domain: SCStreamErrorDomain, code: code.rawValue)
        }
        let dropped = error(.failedApplicationConnectionInterrupted)
        var gate = RecordingGate()
        XCTAssertFalse(gate.claimReconnect(dropped))
        _ = gate.streamReady()
        _ = gate.outputReady()
        XCTAssertFalse(gate.claimReconnect(error(.userStopped)))
        XCTAssertFalse(gate.claimReconnect(error(.userDeclined)))
        XCTAssertFalse(gate.claimReconnect(error(.systemStoppedStream)))
        XCTAssertFalse(gate.claimReconnect(NSError(domain: "Unrelated", code: dropped.code)))
        var stopping = gate
        XCTAssertTrue(stopping.requestStop())
        XCTAssertFalse(stopping.claimReconnect(dropped))
        XCTAssertTrue(gate.claimReconnect(dropped))
        XCTAssertFalse(gate.claimReconnect(dropped))
    }

    func testWindowRetryIsBoundedAndIndependentOfStreamRecovery() {
        let interrupted = NSError(domain: SCStreamErrorDomain,
                                  code: SCStreamError.Code.failedApplicationConnectionInterrupted.rawValue)
        var gate = RecordingGate()
        _ = gate.streamReady()
        _ = gate.outputReady()
        for code in [SCStreamError.Code.userStopped, .userDeclined, .systemStoppedStream] {
            let error = NSError(domain: SCStreamErrorDomain, code: code.rawValue)
            XCTAssertFalse(gate.allowNextUpdate(after: error, currentStream: true))
            XCTAssertFalse(gate.allowNextUpdate(after: error, currentStream: false))
        }
        let unknown = NSError(domain: "Unrelated", code: interrupted.code)
        XCTAssertFalse(gate.allowNextUpdate(after: unknown, currentStream: true))
        var stopped = gate
        XCTAssertTrue(stopped.requestStop())
        XCTAssertFalse(stopped.allowNextUpdate(after: interrupted, currentStream: true))
        XCTAssertTrue(gate.allowNextUpdate(after: interrupted, currentStream: false))
        XCTAssertTrue(gate.allowNextUpdate(after: interrupted, currentStream: true))
        XCTAssertFalse(gate.allowNextUpdate(after: interrupted, currentStream: true))
        XCTAssertTrue(gate.claimReconnect(interrupted))
        XCTAssertFalse(gate.claimReconnect(interrupted))
    }

    func testStopDuringStartupOnlySendsOneStop() {
        var gate = RecordingGate()
        XCTAssertFalse(gate.requestStop())
        XCTAssertFalse(gate.outputReady())
        XCTAssertTrue(gate.streamReady())
        XCTAssertFalse(gate.requestStop())
        XCTAssertFalse(gate.streamReady())
        XCTAssertTrue(gate.finish())
        XCTAssertFalse(gate.finish())
    }

    func testOutputMayStartBeforeStreamCallback() {
        var gate = RecordingGate()
        XCTAssertTrue(gate.outputReady())
        XCTAssertFalse(gate.outputReady())
        XCTAssertFalse(gate.streamReady())
        XCTAssertTrue(gate.requestStop())
        XCTAssertFalse(gate.requestStop())
        XCTAssertTrue(gate.finish())
    }

    /// A 720-second recording with system audio saved only 374 seconds with no warning:
    /// macOS purged startup-disk space, stopped the stream, and the system writer's
    /// finish callback arrived as if the person had pressed Stop.
    func testRecordingOutputFinishingWithoutStopIsAnEarlyEnd() {
        var gate = RecordingGate()
        _ = gate.streamReady()
        _ = gate.outputReady()
        XCTAssertFalse(gate.endedEarly)
        XCTAssertTrue(gate.outputFinished(), "macOS ended the recording, but it was treated as a requested Stop")
        XCTAssertTrue(gate.endedEarly)
        XCTAssertTrue(gate.finish())
        XCTAssertFalse(gate.outputFinished())

        var stopped = RecordingGate()
        _ = stopped.streamReady()
        _ = stopped.outputReady()
        XCTAssertTrue(stopped.requestStop())
        XCTAssertFalse(stopped.outputFinished())
        XCTAssertFalse(stopped.endedEarly)
    }

    func testEarlyEndNoticeNamesTheSystemReasonWhenOneArrives() {
        let storage = NSError(domain: SCStreamErrorDomain, code: -3822)
        XCTAssertEqual(DirectRecorder.earlyEndNotice(storage), CaptureIssue.lowSystemStorage.localizedDescription)
        let generic = DirectRecorder.earlyEndNotice(nil)
        XCTAssertTrue(generic.contains("before you chose Stop"), generic)
    }

    func testTerminalFailureSuppressesLateCallbacks() {
        var gate = RecordingGate()
        XCTAssertTrue(gate.finish())
        XCTAssertFalse(gate.outputReady())
        XCTAssertFalse(gate.requestStop())
        XCTAssertFalse(gate.streamReady())
    }

    @MainActor
    func testTruncatedMovieCannotPassValidation() async throws {
        let folder = try TestFolder.make()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("invalid.mov")
        try Data([0, 0, 0, 20, 0x66, 0x74, 0x79, 0x70]).write(to: url)
        do {
            _ = try await MovieInspector.inspect(url, expected: .init(width: 100, height: 100),
                                                 expectsAudio: false)
            XCTFail("Invalid media should never be marked as complete")
        } catch { XCTAssertTrue(FileManager.default.fileExists(atPath: url.path)) }
    }
}
