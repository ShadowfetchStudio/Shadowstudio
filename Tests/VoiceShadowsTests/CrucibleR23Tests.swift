import StudioTestSupport
import Foundation
import Testing
@testable import VoiceShadows

struct CrucibleR23Tests {
    @Test func emptyClipCannotReplacePreviousExport() throws {
        let folder = StudioTestSpace.root.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let source = folder.appendingPathComponent("empty.wav")
        let destination = folder.appendingPathComponent("previous.wav")
        try writeWAV(destination, seconds: 0.1)
        let previous = try Data(contentsOf: destination)
        try Data().write(to: source)
        #expect(throws: Error.self) { try WorkspaceStore.exportWAV(from: source, to: destination) }
        #expect(try Data(contentsOf: destination) == previous)
    }
}
