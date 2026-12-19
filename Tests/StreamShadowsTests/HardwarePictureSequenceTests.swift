import XCTest
import Synchronization
@testable import StreamShadows

final class HardwarePictureSequenceTests: XCTestCase {
    /// A busy host may miss timer ticks in the independent real-time test.
    /// Here every picture carries its own index. Apply backpressure at the
    /// source and check the decoded identities, without making an FPS claim.
    func testVideoToolboxPreservesNumberedPicturesThroughFlush() throws {
        guard let ffmpeg = RTMPStreamer.detectFFmpegPath() else { throw XCTSkip("Install FFmpeg to decode the sequence.") }
        let folder = TestStorage.root.appendingPathComponent("ss-numbered-\(UUID())", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let movie = folder.appendingPathComponent("numbered.mkv")
        let decoded = folder.appendingPathComponent("numbers.gray")
        let width = 1280, height = 720, fps = 30, count = fps * 5
        let packets = Mutex<[VideoToolboxEncoder.EncodedPacket]>([])
        let available = DispatchSemaphore(value: 4)
        let start = DispatchTime.now().uptimeNanoseconds
        let encoder = try XCTUnwrap(VideoToolboxEncoder(
            width: width, height: height, fps: fps, bitrateKbps: 3000, originNs: start,
            onDrop: { available.signal() }
        ) { packet in
            packets.withLock { $0.append(packet) }
            available.signal()
        })
        defer { encoder.invalidate() }
        let accelerated = encoder.usesHardwareAcceleration
        if ProcessInfo.processInfo.environment["STUDIO_REQUIRE_HARDWARE"] == "1" {
            XCTAssertEqual(accelerated, true)
        }
        let pool = FrameBufferPool()
        for index in 0..<count {
            guard available.wait(timeout: .now() + 5) == .success else {
                return XCTFail("VideoToolbox stopped before picture \(index)")
            }
            let frame = pool.acquire(byteCount: width * height * 4)
            UplinkLatencyBench.drawMarker(index, width: width, height: height, bytesPerRow: width * 4, base: frame.pointer)
            encoder.encode(buffer: frame, captureTimeNs: start + UInt64(index) * 1_000_000_000 / UInt64(fps))
            frame.recycle()
        }
        encoder.flushAndInvalidate()
        let pictures = packets.withLock { $0 }
        XCTAssertEqual(pictures.count, count)
        let header = try XCTUnwrap(pictures.first?.avccHeader)
        var stream = TimestampedCapture.encodedH264Header(width: width, height: height, fps: fps, avcC: header)
        for (index, packet) in pictures.enumerated() {
            XCTAssertEqual(packet.timestampMs, UInt64(index * 1000 / fps))
            stream += TimestampedCapture.packetPrefix(video: true, milliseconds: packet.timestampMs,
                                                      bytes: packet.payload.count, keyframe: packet.isKeyframe)
            stream += packet.payload
        }
        try stream.write(to: movie)
        try MediaCommand.run(ffmpeg, ["-nostdin", "-v", "error", "-xerror", "-i", movie.path, "-map", "0:v:0",
                                      "-vf", "scale=16:1:flags=area", "-pix_fmt", "gray", "-fps_mode", "passthrough",
                                      "-f", "rawvideo", decoded.path], timeout: 30)
        let bars = [UInt8](try Data(contentsOf: decoded))
        guard bars.count == count * 16 else { return XCTFail("Decoded \(bars.count) of \(count * 16) barcode bytes") }
        for i in 0..<count {
            let index = try XCTUnwrap(UplinkLatencyBench.decode(bars[(16 * i)..<(16 * (i + 1))]))
            guard index == i else { return XCTFail("Decoded \(index) instead of picture \(i)") }
        }
        print("Numbered pictures decoded in order=\(count) accelerated=\(accelerated.map(String.init) ?? "unknown")")
    }
}
