import StudioTestSupport
import Foundation
import Testing
@testable import StudioKit

struct CrucibleR21Tests {
    @Test func publishExclusiveFallsBackOnENOTSUPAndPreservesEEXIST() throws {
        let dir = StudioTestSpace.root.appendingPathComponent("sk-r21-\(UUID())", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let src1 = dir.appendingPathComponent("stage1.txt")
        let dst1 = dir.appendingPathComponent("final1.txt")
        try Data("hello".utf8).write(to: src1)

        // Simulate filesystem where RENAME_EXCL returns ENOTSUP (e.g. exFAT / SMB).
        try ExclusiveRename.publish(from: src1, to: dst1, renameExcl: { _, _ in
            errno = ENOTSUP
            return -1
        })
        #expect(try Data(contentsOf: dst1) == Data("hello".utf8))
        #expect(!FileManager.default.fileExists(atPath: src1.path))

        // Destination already exists: fallback must refuse overwrite with EEXIST.
        let src2 = dir.appendingPathComponent("stage2.txt")
        try Data("overwrite".utf8).write(to: src2)
        do {
            try ExclusiveRename.publish(from: src2, to: dst1, renameExcl: { _, _ in
                errno = ENOTSUP
                return -1
            })
            Issue.record("Replaced a published file")
        } catch let error as POSIXError {
            #expect(error.code == .EEXIST)
        }
        #expect(try Data(contentsOf: src2) == Data("overwrite".utf8))
        #expect(try Data(contentsOf: dst1) == Data("hello".utf8))
    }
}
