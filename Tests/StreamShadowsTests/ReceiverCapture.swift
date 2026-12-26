import Foundation
import Darwin

/// A control for slow disks in the two-receiver experiment. Read each raw
/// chunk from FFmpeg immediately, then commit it unmodified on a separate
/// queue. No frame synthesis, timestamp changes, or changes to the sender.
/// Any read, write or capacity failure invalidates the entire measurement.
final class ReceiverCapture: @unchecked Sendable {
    struct Sample {
        var received = 0
        var written = 0
        var pending = 0
        var peak = 0
        var longestReadIntervalMS = 0.0
        var longestWriteMS = 0.0
        var failure: String?
    }

    let pipe = Pipe()
    private let limit: Int
    private let lock = NSLock()
    private var sample = Sample() // lock
    private let drained = DispatchGroup()
    private let writer = DispatchQueue(label: "studio.tests.write-receiver")
    private let write: @Sendable (Data) throws -> Void
    private let close: @Sendable () throws -> Void

    init(limit: Int, write: @escaping @Sendable (Data) throws -> Void,
         close: @escaping @Sendable () throws -> Void = {}) {
        self.limit = limit
        self.write = write
        self.close = close
    }

    convenience init(file: URL) throws {
        try Data().write(to: file, options: .withoutOverwriting)
        let output = try FileHandle(forWritingTo: file)
        self.init(limit: 8 * 1_024 * 1_024, write: { try output.write(contentsOf: $0) },
                  close: { try output.close() })
    }

    func start() {
        drained.enter()
        DispatchQueue.global(qos: .userInitiated).async { [self] in
            let input = pipe.fileHandleForReading
            defer {
                try? input.close()
                writer.async { [self] in
                    defer { drained.leave() }
                    do { try close() } catch { fail("Closing receiver file: \(error)") }
                }
            }
            var bytes = [UInt8](repeating: 0, count: 64 * 1_024)
            var previous: UInt64?
            while true {
                let count = Darwin.read(input.fileDescriptor, &bytes, bytes.count)
                if count == 0 { return }
                if count < 0 {
                    if errno == EINTR { continue }
                    fail("Receiver read errno \(errno)")
                    return
                }
                let now = DispatchTime.now().uptimeNanoseconds
                let interval = Double(now - (previous ?? now)) / 1e6
                previous = now
                let accepted = lock.withLock {
                    sample.received += count
                    sample.longestReadIntervalMS = max(sample.longestReadIntervalMS, interval)
                    guard sample.failure == nil else { return false }
                    guard count <= limit - sample.pending else {
                        sample.failure = "Receiver queue exceeded \(limit) bytes"
                        return false
                    }
                    sample.pending += count
                    sample.peak = max(sample.peak, sample.pending)
                    return true
                }
                // Continue draining after a failure to avoid wedging the producer.
                guard accepted else { continue }
                let data = Data(bytes.prefix(count))
                writer.async { [self] in
                    defer { lock.withLock { sample.pending -= count } }
                    do {
                        let start = DispatchTime.now().uptimeNanoseconds
                        try write(data)
                        let ms = Double(DispatchTime.now().uptimeNanoseconds - start) / 1e6
                        lock.withLock {
                            sample.written += count
                            sample.longestWriteMS = max(sample.longestWriteMS, ms)
                        }
                    } catch { fail("Receiver write: \(error)") }
                }
            }
        }
    }

    private func fail(_ message: String) {
        lock.withLock { sample.failure = sample.failure ?? message }
    }

    /// A non-blocking snapshot. A test can observe real progress before asking the sink to drain.
    var progress: Sample { lock.withLock { sample } }

    func finish() -> Sample {
        if drained.wait(timeout: .now() + 30) != .success { fail("Receiver did not drain") }
        return lock.withLock { sample }
    }
}
