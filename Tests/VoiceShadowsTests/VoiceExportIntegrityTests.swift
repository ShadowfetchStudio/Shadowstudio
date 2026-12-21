import AVFoundation
import Foundation
import StudioTestSupport
import Testing
@testable import VoiceShadows

struct VoiceExportIntegrityTests {
    enum Interruption: CaseIterable, Sendable { case truncated, nonfinite, cancelled }

    @Test(arguments: Interruption.allCases)
    func interruptedExportKeepsPreviousTake(_ interruption: Interruption) async throws {
        let folder = StudioTestSpace.root.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let source = folder.appendingPathComponent("new.wav")
        let destination = folder.appendingPathComponent("previous.wav")
        try writeWAV(destination, seconds: 0.1)
        let previous = try Data(contentsOf: destination)

        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 1))
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 48000))
        buffer.frameLength = buffer.frameCapacity
        for i in 0..<Int(buffer.frameLength) { buffer.floatChannelData![0][i] = 0.25 }
        if interruption == .nonfinite {
            buffer.floatChannelData![0][Int(buffer.frameLength) - 1] = .nan
        }
        let file = try AVAudioFile(forWriting: source, settings: buffer.format.settings)
        try file.write(from: buffer)
        file.close()
        if interruption == .truncated {
            var bytes = try Data(contentsOf: source)
            bytes.removeLast(4096)
            try bytes.write(to: source)
        }
        if interruption == .cancelled {
            let result = await Task {
                withUnsafeCurrentTask { $0?.cancel() }
                try WorkspaceStore.exportWAV(from: source, to: destination)
            }.result
            guard case .failure(let error) = result, error is CancellationError else {
                Issue.record("Cancelled export did not throw CancellationError")
                #expect(try Data(contentsOf: destination) == previous)
                return
            }
        } else {
            #expect(throws: Error.self) { try WorkspaceStore.exportWAV(from: source, to: destination) }
        }
        #expect(try Data(contentsOf: destination) == previous)
    }

    @MainActor @Test func cancelledBackgroundExportDoesNotReplacePreviousTake() async throws {
        let root = StudioTestSpace.root.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = WorkspaceStore(root: root)
        await store.openLibrary()
        let clip = GeneratedClip(id: UUID(), referenceId: UUID(), referenceName: "A", scriptText: "",
            audioFilename: "new.wav", duration: 1, presetLabel: "Test", createdAt: Date())
        try writeWAV(store.audioURL(for: clip), seconds: 1)
        let destination = root.appendingPathComponent("previous.wav")
        try writeWAV(destination, seconds: 0.1)
        let previous = try Data(contentsOf: destination)
        await Task { @MainActor in
            withUnsafeCurrentTask { $0?.cancel() }
            await store.export(clip, to: destination)
        }.value
        #expect(try Data(contentsOf: destination) == previous)
        #expect(store.bannerAction != .showInFinder(destination))
    }
}
