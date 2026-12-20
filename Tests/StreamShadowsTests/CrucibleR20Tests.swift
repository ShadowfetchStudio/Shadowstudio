import Foundation
import XCTest
@testable import StreamShadows

final class CrucibleR20Tests: XCTestCase {
    private func openFileDescriptorCount() -> Int {
        (try? FileManager.default.contentsOfDirectory(atPath: "/dev/fd").count) ?? -1
    }

    func testFailedLaunchCleansUpConnectionRoutesAndPhase() throws {
        let dir = TestStorage.root.appendingPathComponent("ss-r20-\(UUID())", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: dir) }

        // Executable bit set, but empty/unexecutable binary so Process.run() throws ENOEXEC.
        let badFFmpeg = dir.appendingPathComponent("bad-ffmpeg")
        try Data().write(to: badFFmpeg)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: badFFmpeg.path)

        let streamer = RTMPStreamer()
        let destA = StreamDestinationConfig(platform: .custom, isEnabled: true, ingestURL: "rtmp://127.0.0.1:1935/live", streamKey: "keyA")
        let destB = StreamDestinationConfig(platform: .youtube, isEnabled: true, ingestURL: "rtmp://127.0.0.1:1936/live", streamKey: "keyB")

        let beforeFDs = openFileDescriptorCount()
        for _ in 0..<6 {
            XCTAssertThrowsError(try streamer.start(
                destinations: [destA, destB],
                preset: .p720_30,
                encoder: .softwareX264,
                customFFmpegPath: badFFmpeg.path
            )) { error in
                guard case RTMPStreamerError.processFailedToStart = error else {
                    XCTFail("Expected processFailedToStart, got \(error)")
                    return
                }
            }
        }
        // Single-destination path also exercises PublishingConnection cleanup on failed proc.run().
        XCTAssertThrowsError(try streamer.start(
            destinations: [destA],
            preset: .p720_30,
            encoder: .softwareX264,
            customFFmpegPath: badFFmpeg.path
        ))
        // Allow brief settling for dispatch cleanup.
        Thread.sleep(forTimeInterval: 0.2)
        let afterFDs = openFileDescriptorCount()
        XCTAssertLessThanOrEqual(afterFDs - beforeFDs, 4, "Failed launches leaked file descriptors (\(beforeFDs) -> \(afterFDs))")
    }
}
