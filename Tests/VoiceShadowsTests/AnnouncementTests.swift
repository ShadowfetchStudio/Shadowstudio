import Foundation
import StudioTestSupport
import Testing
@testable import VoiceShadows

/// Each finished or failed job is spoken once, with the words on screen.
@MainActor @Suite struct AnnouncementTests {
    private final class Heard { var messages: [String] = [] }

    private func openStore() async -> (WorkspaceStore, Heard) {
        let store = WorkspaceStore(root: StudioTestSpace.root.appendingPathComponent("vs-announce-\(UUID())"))
        await store.openLibrary()
        let heard = Heard()
        store.announce = { heard.messages.append($0) }
        return (store, heard)
    }

    private func settle(_ store: WorkspaceStore) async throws {
        for _ in 0..<500 where store.pendingFileWork || store.isTranscribing {
            try await Task.sleep(for: .milliseconds(10))
        }
    }

    @Test func takesAndExportsAreSpokenOnce() async throws {
        let (store, heard) = await openStore()
        defer { try? FileManager.default.removeItem(at: store.projectRoot) }
        let take = store.makeNewRecordingURL()
        try writeWAV(take, seconds: 4)
        store.scheduleRecordedTake(url: take, script: CalibrationScript.all[0])
        try await settle(store)
        #expect(heard.messages == [try #require(store.statusBanner)])

        heard.messages = []
        store.scheduleRecordedTake(url: store.makeNewRecordingURL(), script: CalibrationScript.all[0])
        try await settle(store)
        #expect(heard.messages == [try #require(store.errorBanner)])

        heard.messages = []
        let clip = GeneratedClip(id: UUID(), referenceId: UUID(), referenceName: "A", scriptText: "",
            audioFilename: "a.wav", duration: 1, presetLabel: "Test", createdAt: Date())
        try writeWAV(store.audioURL(for: clip), seconds: 1)
        await store.export(clip, to: store.projectRoot.appendingPathComponent("a.wav"))
        #expect(heard.messages == [try #require(store.statusBanner)])

        heard.messages = []
        await store.export(clip, to: store.projectRoot.appendingPathComponent("missing/a.wav"))
        #expect(heard.messages == [try #require(store.errorBanner)])
    }

    @Test func importsAndTranscriptionsAreSpokenOnce() async throws {
        let (store, heard) = await openStore()
        defer { try? FileManager.default.removeItem(at: store.projectRoot) }
        store.transcribesWithoutAsking = { false }
        let good = store.projectRoot.appendingPathComponent("good.wav")
        let bad = store.projectRoot.appendingPathComponent("bad.wav")
        try writeWAV(good, seconds: 4)
        try Data([1]).write(to: bad)
        for files in [[good], [bad], [good, bad, good]] {
            heard.messages = []
            store.importAudioFiles(files)
            try await settle(store)
            #expect(heard.messages == [try #require(store.errorBanner ?? store.statusBanner)])
        }
        for fails in [false, true] {
            heard.messages = []
            store.transcriber = { _ in
                if fails { throw CocoaError(.fileReadUnknown) }
                return "Sample words"
            }
            store.autoTranscribeSelected()
            try await settle(store)
            #expect(heard.messages == [try #require(store.errorBanner ?? store.statusBanner)])
        }
    }

    @Test(arguments: [true, false]) func generationIsSpokenOnce(_ succeeds: Bool) async throws {
        let fixture = try await GenerationFixture(warm: true, worker: """
            echo '{"type":"progress","message":"Working"}'
            \(succeeds ? #"cp "$reference" "$output""# : "exit 3")
            """)
        defer { fixture.cleanUp() }
        let heard = Heard()
        fixture.store.announce = { heard.messages.append($0) }
        fixture.start()
        try await fixture.wait { !fixture.store.isGenerating }
        #expect(heard.messages == [try #require(fixture.store.errorBanner ?? fixture.store.statusBanner)])
    }
}
