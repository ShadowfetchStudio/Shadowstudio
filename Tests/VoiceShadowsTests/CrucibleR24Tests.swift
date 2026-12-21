import StudioTestSupport
import Foundation
import Testing
@testable import VoiceShadows

struct CrucibleR24Tests {
    @Test func malformedAudioCannotReplacePreviousExport() throws {
        let folder = StudioTestSpace.root.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let destination = folder.appendingPathComponent("previous.wav")
        try writeWAV(destination, seconds: 0.1)
        let previous = try Data(contentsOf: destination)

        let garbage = folder.appendingPathComponent("corrupt.wav")
        try Data("not a real wave file at all".utf8).write(to: garbage)
        #expect(throws: Error.self) { try WorkspaceStore.exportWAV(from: garbage, to: destination) }
        #expect(try Data(contentsOf: destination) == previous)

        let zeroFrames = folder.appendingPathComponent("zero.wav")
        try writeWAV(zeroFrames, seconds: 0)
        #expect(throws: Error.self) { try WorkspaceStore.exportWAV(from: zeroFrames, to: destination) }
        #expect(try Data(contentsOf: destination) == previous)
    }
}
