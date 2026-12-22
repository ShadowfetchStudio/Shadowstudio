import CoreMedia
import os
import XCTest
@testable import StreamShadows

/// Plays hours of steady, late or drifting input through the real mixer on a simulated clock and
/// measures how old each block is when it is heard.
final class AudioBacklogTests: XCTestCase {
    private struct Input {
        var microphone = true
        var seconds = 600
        /// How fast the capture clock runs against the Mac clock.
        var partsPerMillion = 0.0
        var lateAtMs: Double?
        var lateMs = 0.0
        var everyMs: Double?
        /// Packets due in the 120 ms from here never arrive, less than the backlog a 200 ms late delivery leaves.
        var lostAtMs: Double?
        var microphoneDelayMs = 0
        /// Real devices stamp each packet with its capture time. Without stamps the mixer uses arrival time.
        var stamped = true
    }

    private struct Heard {
        var delays: [Double?] = []
        var silentBlocks = 0
        func delay(atMs time: Double) -> Double { delays[Int(time / 20) - 1] ?? .infinity }
        var worst: Double { delays.compactMap { $0 }.max() ?? .infinity }
    }

    private struct NoMonitor: AudioMonitorOutput {
        func setEnabled(_ enabled: Bool, onFailure: (@Sendable () -> Void)?) {}
        func play(interleavedStereo samples: [Float], gain: Float, limit: Bool) {}
        func stop() {}
    }

    private static let frames = 960

    /// A one-second ramp tells the capture time of any sample. The right channel is half a second ahead,
    /// so one channel is always away from the wrap. Fifty blocks repeat for the whole run.
    private func rampBlocks() throws -> [CMBlockBuffer] {
        try (0..<50).map { block in
            let samples = (0..<(2 * Self.frames)).map { index -> Float in
                let frame = block * Self.frames + index / 2 + (index % 2) * 24_000
                return 0.1 + 0.7 * Float(frame % 48_000) / 48_000
            }
            let bytes = samples.count * MemoryLayout<Float>.size
            var buffer: CMBlockBuffer?
            CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: bytes, blockAllocator: nil,
                                               customBlockSource: nil, offsetToData: 0, dataLength: bytes,
                                               flags: kCMBlockBufferAssureMemoryNowFlag, blockBufferOut: &buffer)
            let data = try XCTUnwrap(buffer)
            samples.withUnsafeBytes {
                _ = CMBlockBufferReplaceDataBytes(with: $0.baseAddress!, blockBuffer: data, offsetIntoDestination: 0, dataLength: bytes)
            }
            return data
        }
    }

    private func stereoFormat() throws -> CMAudioFormatDescription {
        var stream = AudioStreamBasicDescription(
            mSampleRate: 48_000, mFormatID: kAudioFormatLinearPCM,
            mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked,
            mBytesPerPacket: 8, mFramesPerPacket: 1, mBytesPerFrame: 8, mChannelsPerFrame: 2, mBitsPerChannel: 32, mReserved: 0)
        var format: CMAudioFormatDescription?
        CMAudioFormatDescriptionCreate(allocator: nil, asbd: &stream, layoutSize: 0, layout: nil, magicCookieSize: 0,
                                       magicCookie: nil, extensions: nil, formatDescriptionOut: &format)
        return try XCTUnwrap(format)
    }

    private func packet(_ data: CMBlockBuffer, _ format: CMAudioFormatDescription, at time: CMTime) throws -> CMSampleBuffer {
        var result: CMSampleBuffer?
        CMAudioSampleBufferCreateReadyWithPacketDescriptions(
            allocator: nil, dataBuffer: data, formatDescription: format, sampleCount: Self.frames,
            presentationTimeStamp: time, packetDescriptions: nil, sampleBufferOut: &result)
        return try XCTUnwrap(result)
    }

    private func play(_ input: Input) throws -> Heard {
        let start = 1_000.0, clock = OSAllocatedUnfairLock(initialState: UInt64(1_000_000_000))
        func set(_ ms: Double) { clock.withLock { $0 = UInt64((start + ms) * 1_000_000) } }
        let mixer = AudioMixer(uptimeNanoseconds: { clock.withLock { $0 } }, monitor: NoMonitor())
        let output = OSAllocatedUnfairLock<Data?>(initialState: nil)
        mixer.onTimestampedPCMFrame = { pcm, _ in output.withLock { $0 = pcm } }
        var settings = AudioMixerSettings()
        settings.isStreaming = true
        settings.micAudioEnabled = input.microphone
        settings.systemAudioEnabled = !input.microphone
        settings.micDelayMs = input.microphoneDelayMs
        mixer.updateSettings(settings)

        let frameMs = (1 - input.partsPerMillion / 1_000_000) / 48
        func arrival(_ number: Int) -> Double {
            let due = Double(number * Self.frames) * frameMs + 5
            if let late = input.lateAtMs, due >= late, due < late + input.lateMs { return late + input.lateMs }
            if let every = input.everyMs, due > every {
                let since = due.truncatingRemainder(dividingBy: every)
                if since < input.lateMs { return due + input.lateMs - since }
            }
            return due
        }

        let blocks = try rampBlocks(), format = try stereoFormat()
        var heard = Heard(), number = 1
        let settled = 3 + input.microphoneDelayMs / 20
        for tick in 1...(input.seconds * 50) {
            let slot = Double(tick) * 20
            try autoreleasepool {
                while arrival(number) <= slot {
                    set(arrival(number))
                    let first = (number - 1) * Self.frames
                    let time = input.stamped ? CMTime(seconds: (start + Double(first) * frameMs) / 1_000, preferredTimescale: 1_000_000_000) : .zero
                    let audio = try packet(blocks[(number - 1) % 50], format, at: time)
                    let lost = input.lostAtMs.map { (0..<120).contains(arrival(number) - $0) } ?? false
                    if !lost {
                        if input.microphone { mixer.appendMicAudio(audio) } else { mixer.appendSystemAudio(audio) }
                    }
                    number += 1
                }
            }
            set(slot)
            output.withLock { $0 = nil }
            mixer.mixOnce()
            let pcm = try XCTUnwrap(output.withLock { $0 })
            let (left, right, silent) = pcm.withUnsafeBytes { bytes in
                let samples = bytes.bindMemory(to: Int16.self)
                // The ramp never reaches zero, so any zero at either end or the middle is missing audio.
                return (Double(samples[0]) / 32_767, Double(samples[1]) / 32_767,
                        [0, Self.frames, 2 * Self.frames - 2].contains { samples[$0] == 0 })
            }
            if silent, tick > settled { heard.silentBlocks += 1 }
            guard left > 0 else { heard.delays.append(nil); continue }
            let useLeft = left > 0.2 && left < 0.7
            let phase = ((useLeft ? left : right) - 0.1) / 0.7 * 48_000 - (useLeft ? 0 : 24_000)
            let latest = slot / frameMs
            let frame = phase + ((latest - phase) / 48_000).rounded(.down) * 48_000
            heard.delays.append(slot - frame * frameMs)
        }
        return heard
    }

    private func forBothSources(_ input: Input, _ check: (Heard, String) -> Void) throws {
        for microphone in [true, false] {
            for stamped in [true, false] {
                var input = input
                input.microphone = microphone
                input.stamped = stamped
                check(try play(input), "\(microphone ? "microphone" : "system audio"), \(stamped ? "stamped" : "unstamped")")
            }
        }
    }

    func testOneLateDeliveryRecovers() throws {
        try forBothSources(Input(seconds: 40, lateAtMs: 5_000, lateMs: 200)) { heard, source in
            XCTAssertEqual(heard.delay(atMs: 4_000), 40, accuracy: 1, source)
            XCTAssertEqual(heard.delay(atMs: 5_300), 220, accuracy: 1, source)
            XCTAssertLessThanOrEqual(heard.delay(atMs: 25_000), 110, source)
            XCTAssertLessThanOrEqual(heard.delay(atMs: 40_000), 85, source)
            XCTAssertLessThanOrEqual(heard.silentBlocks, 9, source) // The late delivery itself.
        }
    }

    func testFastAndSlowClocksStayBoundedForAnHour() throws {
        for microphone in [true, false] {
            let fast = try play(Input(microphone: microphone, seconds: 3_600, partsPerMillion: 50))
            XCTAssertLessThanOrEqual(fast.worst, 110)
            XCTAssertEqual(fast.silentBlocks, 0)
            let slow = try play(Input(microphone: microphone, seconds: 3_600, partsPerMillion: -50))
            XCTAssertLessThanOrEqual(slow.worst, 110)
            XCTAssertLessThanOrEqual(slow.silentBlocks, 9) // The count without any trim.
        }
    }

    func testRepeatedLateDeliveriesDoNotAddDropouts() throws {
        // Seconds between late deliveries, and the silent blocks allowed in ten minutes. Without any trim it is 5.
        for (interval, limit) in [(3, 5), (15, 15), (40, 15), (90, 15)] {
            try forBothSources(Input(lateMs: 120, everyMs: Double(interval) * 1_000)) { heard, source in
                XCTAssertLessThanOrEqual(heard.silentBlocks, limit, "Every \(interval) s, \(source)")
                XCTAssertLessThanOrEqual(heard.worst, 145, "Every \(interval) s, \(source)")
            }
        }
    }

    /// Late packets were once padded with silence as if they were lost, so drift plus late deliveries filled the buffer.
    func testLateDeliveriesOnADriftingClockStayBounded() throws {
        for microphone in [true, false] {
            for drift in [50.0, -50] {
                let heard = try play(Input(microphone: microphone, seconds: 1_800, partsPerMillion: drift, lateMs: 120, everyMs: 3_000))
                XCTAssertLessThanOrEqual(heard.worst, 200, "\(drift) ppm")
                XCTAssertLessThanOrEqual(heard.silentBlocks, 15, "\(drift) ppm")
            }
        }
    }

    /// Sound after a real gap must keep its own time, even while a backlog is waiting to be played.
    func testLostPacketsStillLeaveTheirGap() throws {
        try forBothSources(Input(seconds: 12, lateAtMs: 5_000, lateMs: 200, lostAtMs: 8_000)) { heard, source in
            XCTAssertEqual(heard.delay(atMs: 7_900), 220, accuracy: 1, source)
            XCTAssertEqual(heard.delay(atMs: 9_000), 220, accuracy: 1, source)
        }
    }

    func testRecoveryKeepsTheChosenMicrophoneDelay() throws {
        let heard = try play(Input(seconds: 40, lateAtMs: 5_000, lateMs: 200, microphoneDelayMs: 200))
        XCTAssertEqual(heard.delay(atMs: 4_000), 240, accuracy: 1)
        XCTAssertGreaterThanOrEqual(heard.delay(atMs: 40_000), 240)
        XCTAssertLessThanOrEqual(heard.delay(atMs: 40_000), 285)
    }

    /// Fills a buffer from `sample`, lets the trim run, and returns everything it played.
    private func trimmed(seconds: Int, backlogBlocks: Int, sample: (Int) -> Float) -> (heard: [Float], left: Int) {
        var buffer = FloatRingBuffer(capacity: 48_000), trim = BacklogTrim()
        var next = 0, heard: [Float] = []
        func push() {
            buffer.push((0..<(2 * Self.frames)).map { sample(next + $0 / 2) })
            next += Self.frames
        }
        for _ in 0..<backlogBlocks { push() }
        var block = [Float](repeating: 0, count: 2 * Self.frames)
        for _ in 0..<(seconds * 50) {
            push()
            trim.pop(&buffer, into: &block)
            heard += stride(from: 0, to: block.count, by: 2).map { block[$0] }
        }
        return (heard, buffer.count / 2)
    }

    func testTrimPlaysSmoothlyThroughSound() {
        let step = 2 * Float.pi * 440 / 48_000
        let result = trimmed(seconds: 30, backlogBlocks: 9) { 0.5 * sin(Float($0 % 48_000) * step) }
        XCTAssertEqual(result.left, 2 * Self.frames, accuracy: 20)
        let largest = zip(result.heard, result.heard.dropFirst()).map { abs($1 - $0) }.max() ?? 1
        XCTAssertLessThanOrEqual(largest, 0.5 * step * 1.02, "A trim made a step in a steady tone")
    }

    func testTrimSkipsQuietAudioFirst() {
        // Sound for nine seconds, then a pause. Playing 1% faster would remove only 10 ms in the pause's first second.
        let sample = { (frame: Int) -> Float in frame < 9 * 48_000 ? 0.5 : 0.001 }
        XCTAssertGreaterThan(trimmed(seconds: 9, backlogBlocks: 9, sample: sample).left, 7 * Self.frames)
        let paused = trimmed(seconds: 10, backlogBlocks: 9, sample: sample)
        XCTAssertLessThanOrEqual(paused.left, 3 * Self.frames)
        XCTAssertFalse(paused.heard.contains(0))
    }
}
