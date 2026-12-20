import XCTest
import Foundation

final class ReceiverCaptureTests: XCTestCase {
    func testSlowDiskDoesNotStopInputOrChangeBytes() throws {
        let folder = TestStorage.root.appendingPathComponent("capture-\(UUID())")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("captured.flv")
        try Data().write(to: file, options: .withoutOverwriting)
        let output = try FileHandle(forWritingTo: file)
        let held = DispatchSemaphore(value: 0)
        let payload = Data((0..<262_144).map { UInt8($0 % 251) })
        let capture = ReceiverCapture(limit: payload.count, write: { data in
            if try output.offset() == 0, held.wait(timeout: .now() + 5) != .success {
                throw CocoaError(.fileWriteUnknown)
            }
            try output.write(contentsOf: data)
        }, close: { try output.close() })
        capture.start()
        let producer = capture.pipe.fileHandleForWriting
        defer {
            held.signal()
            try? producer.close()
        }
        try producer.write(contentsOf: payload)
        try producer.close()
        held.signal()
        let sample = capture.finish()
        XCTAssertNil(sample.failure)
        XCTAssertEqual(sample.written, payload.count)
        XCTAssertEqual(sample.received, payload.count)
        XCTAssertEqual(sample.pending, 0)
        XCTAssertLessThanOrEqual(sample.peak, payload.count)
        XCTAssertEqual(try Data(contentsOf: file), payload)
        XCTAssertThrowsError(try ReceiverCapture(file: file))
        XCTAssertEqual(try Data(contentsOf: file), payload)
    }

    func testOverflowAndWriteErrorsInvalidateTheCapture() throws {
        for limit in [0, 4096] {
            let capture = ReceiverCapture(limit: limit, write: { _ in throw CocoaError(.fileWriteOutOfSpace) })
            capture.start()
            let producer = capture.pipe.fileHandleForWriting
            try producer.write(contentsOf: Data(repeating: 0xcc, count: 4096))
            try producer.close()
            let sample = capture.finish()
            XCTAssertTrue(sample.failure?.contains(limit == 0 ? "queue exceeded" : "Receiver write") == true)
            XCTAssertEqual(sample.pending, 0)
            XCTAssertEqual(sample.received, 4096)
            XCTAssertEqual(sample.written, 0)
        }
    }
}
