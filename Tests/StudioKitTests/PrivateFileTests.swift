import StudioTestSupport
import Darwin
import Foundation
import StudioKit
import Testing

struct PrivateFileTests {
    private func withFile(_ test: (URL, PrivateFile) throws -> Void) throws {
        let folder = StudioTestSpace.root.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let path = folder.appending(path: "Local")
        try test(path, PrivateFile(path, create: true))
    }

    @Test func competingOperationReturnsWithoutWaitingForTheWriter() throws {
        try withFile { path, first in
            let other = try PrivateFile(path)
            try first.locked {
                #expect(throws: (any Error).self) { try other.locked { Issue.record("Second lock acquired") } }
                #expect(try first.read() == nil)
                try first.publish(Data())
            }
            try other.locked {
                #expect(try other.read() == Data())
                try other.publish(Data([1, 2]))
            }
            let mode = try FileManager.default.attributesOfItem(atPath: path.path)[.posixPermissions] as? Int
            #expect(mode == 0o600)
            #expect(throws: (any Error).self) { _ = try first.read(limit: 1) }
            #expect(try first.read(limit: 2) == Data([1, 2]))
        }
    }

    @Test(arguments: [true, false])
    func changedDestinationStaysIntact(initial: Bool) throws {
        try withFile { path, file in
            if initial { try Data([0]).write(to: path) }
            try file.locked {
                _ = try file.read()
                try Data([1]).write(to: path, options: .atomic)
                #expect(throws: (any Error).self) { try file.publish(Data([2])) }
                if initial {
                    #expect(throws: (any Error).self) { try file.remove() }
                    #expect(throws: (any Error).self) { try file.preserve(as: path.appendingPathExtension("repair")) }
                }
                #expect(try Data(contentsOf: path) == Data([1]))
            }
            let contents = try FileManager.default.contentsOfDirectory(atPath: path.deletingLastPathComponent().path)
            #expect(Set(contents) == ["Local", "Local.lock"])
        }
    }

    @Test func movingTheFolderCannotRedirectTheWriter() throws {
        try withFile { path, file in
            let folder = path.deletingLastPathComponent()
            let moved = folder.appendingPathExtension("before")
            let manager = FileManager.default
            try file.locked {
                _ = try file.read()
                try manager.moveItem(at: folder, to: moved)
                defer { try? manager.removeItem(at: moved) }
                try manager.createDirectory(at: folder, withIntermediateDirectories: false)
                try Data([7]).write(to: path)
                try file.publish(Data([9]))
                #expect(try Data(contentsOf: path) == Data([7]))
                #expect(try Data(contentsOf: moved.appending(path: "Local")) == Data([9]))
            }
        }
    }
}
