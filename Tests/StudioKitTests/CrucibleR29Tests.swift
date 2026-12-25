import Darwin
import Foundation
import StudioKit
import StudioTestSupport
import Testing

@Suite("Crucible R29 — PrivateFile.preserve boundaries")
struct CrucibleR29PrivateFileTests {
    /// SS29-02: PrivateFile.preserve(as:) must not append a trailing dot when the backup
    /// name has no extension, and must refuse a backup URL in a different directory.
    @Test func preserveWithoutExtensionAvoidsTrailingDotAndRejectsCrossDirectoryBackup() throws {
        let root = StudioTestSpace.root.appending(path: "r29-private-\(UUID())", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: root) }
        let dirA = root.appending(path: "a", directoryHint: .isDirectory)
        let dirB = root.appending(path: "b", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: dirA, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: dirB, withIntermediateDirectories: true)

        // 1. Extensionless backup collision must produce "backup 2", NOT "backup 2.".
        let source = dirA.appending(path: "token")
        let backup = dirA.appending(path: "backup")
        try Data("existing".utf8).write(to: backup)
        try Data("damaged".utf8).write(to: source)
        let file = try PrivateFile(source)
        try file.locked {
            _ = try file.read()
            try file.preserve(as: backup)
        }
        let expected = dirA.appending(path: "backup 2")
        let strayDot = dirA.appending(path: "backup 2.")
        #expect(FileManager.default.fileExists(atPath: expected.path))
        #expect(!FileManager.default.fileExists(atPath: strayDot.path))
        #expect(try Data(contentsOf: expected) == Data("damaged".utf8))

        // 2. Cross-directory backup URL must throw EXDEV rather than silently writing into dirA.
        try Data("second".utf8).write(to: source)
        let crossFile = try PrivateFile(source)
        try crossFile.locked {
            _ = try crossFile.read()
            #expect(throws: POSIXError.self) {
                try crossFile.preserve(as: dirB.appending(path: "elsewhere"))
            }
        }
        #expect(FileManager.default.fileExists(atPath: source.path))
        #expect(!FileManager.default.fileExists(atPath: dirA.appending(path: "elsewhere").path))
    }
}
