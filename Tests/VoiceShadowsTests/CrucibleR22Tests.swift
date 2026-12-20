import AppKit
import Foundation
import StudioTestSupport
import Testing
@testable import VoiceShadows

@MainActor struct CrucibleR22Tests {
    @Test func finishedTakeBlocksQuitBeforeAnalysisStarts() async throws {
        let root = StudioTestSpace.root.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = WorkspaceStore(root: root)
        await store.openLibrary()
        let audio = store.makeNewRecordingURL()
        try writeWAV(audio, seconds: 4)
        store.scheduleRecordedTake(url: audio, script: .untitled)
        #expect(store.pendingFileWork)
        let end = ContinuousClock.now + .seconds(15)
        while store.pendingFileWork && ContinuousClock.now < end {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(!store.pendingFileWork)
        #expect(store.references.first?.audioFilename == audio.lastPathComponent)
    }

    @Test func queuedImportsBlockQuitUntilLibraryIsSaved() async throws {
        let root = StudioTestSpace.root.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = WorkspaceStore(root: root)
        await store.openLibrary()
        let audio = root.appendingPathComponent("take.wav")
        try writeWAV(audio, seconds: 4)
        store.importAudioFiles([audio, audio])
        store.importAudioFiles([audio, root.appendingPathComponent("missing.wav")])
        #expect(store.importsInProgress == 2)
        let delegate = StudioAppDelegate()
        delegate.store = store
        #expect(delegate.applicationShouldTerminate(NSApplication.shared) == .terminateCancel)
        let end = ContinuousClock.now + .seconds(15)
        repeat { try await Task.sleep(for: .milliseconds(20)) }
        while store.importsInProgress > 0 && ContinuousClock.now < end
        #expect(store.importsInProgress == 0)
        #expect(store.references.count == 3)
        #expect(delegate.applicationShouldTerminate(NSApplication.shared) == .terminateNow)
        let restored = WorkspaceStore(root: root)
        await restored.openLibrary()
        #expect(restored.references.count == 3)
    }
}
