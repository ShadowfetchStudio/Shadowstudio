import StudioTestSupport
import Foundation
import Testing
@testable import ClipShadows

struct CrucibleR20Tests {
    @Test func subtitleImportRejectsNonRegularFIFOAndOversizedFilesWithoutHanging() async throws {
        let dir = StudioTestSpace.root.appendingPathComponent("cs-r20-\(UUID())", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        // 1. Named pipe (FIFO) must be rejected immediately rather than hanging indefinitely.
        let fifo = dir.appendingPathComponent("hang.srt")
        #expect(mkfifo(fifo.path, 0o600) == 0)
        let started = ContinuousClock.now
        let rejectedFIFO = await withTaskGroup(of: Bool.self) { group in
            group.addTask {
                do {
                    _ = try await EditorStore.readCaptions(fifo)
                    return false
                } catch {
                    return true
                }
            }
            group.addTask {
                try? await Task.sleep(for: .seconds(2))
                return false
            }
            let result = await group.next() ?? false
            group.cancelAll()
            return result
        }
        #expect(rejectedFIFO, "readCaptions hung or failed to reject a FIFO")
        #expect(ContinuousClock.now - started < .seconds(2))

        // 2. Oversized file (> 10 MiB) must be rejected before reading into memory.
        let huge = dir.appendingPathComponent("huge.srt")
        FileManager.default.createFile(atPath: huge.path, contents: nil)
        let handle = try FileHandle(forWritingTo: huge)
        try handle.truncate(atOffset: 11 * 1024 * 1024)
        try handle.close()
        await #expect(throws: EditorError.self) {
            _ = try await EditorStore.readCaptions(huge)
        }
    }
}
