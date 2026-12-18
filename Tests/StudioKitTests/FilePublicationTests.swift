import Darwin
import Foundation
import StudioTestSupport
import Testing
@testable import StudioKit

struct FilePublicationTests {
    @Test(arguments: [true, false], [true, false])
    func recoverUnlinkedFile(clone: Bool, occupied: Bool) throws {
        let manager = FileManager.default
        let root = StudioTestSpace.root.appending(path: UUID().uuidString)
        try manager.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? manager.removeItem(at: root) }
        let stage = root.appending(path: ".take.mov")
        let bytes = Data(repeating: 0x73, count: 2_000_003)
        try bytes.write(to: stage)
        let folder = try SaveDirectory(containing: stage)
        let directory = try folder.descriptor(containing: stage)
        defer { close(directory) }
        let held = try FileHandle(forReadingFrom: stage)
        defer { try? held.close() }
        try manager.removeItem(at: stage)
        if occupied { try Data("later".utf8).write(to: stage) }
        let name = try #require(FilePublication.recover(held.fileDescriptor, in: directory, as: stage, allowClone: clone))
        let recovered = root.appending(path: name)
        #expect(try Data(contentsOf: recovered) == bytes)
        #expect(recovered.pathExtension == "mov")
        #expect((name == stage.lastPathComponent) != occupied)
        if occupied { #expect(try Data(contentsOf: stage) == Data("later".utf8)) }
        #expect(try manager.contentsOfDirectory(atPath: root.path).count == (occupied ? 2 : 1))
    }
}
