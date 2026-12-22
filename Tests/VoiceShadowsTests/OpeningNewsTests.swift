import AppKit
import StudioTestSupport
import SwiftUI
import Testing
@testable import VoiceShadows

/// A11Y-S8. What appears on screen without being asked for is spoken too, once.
@MainActor @Suite struct OpeningNewsTests {
    private final class Heard { var messages: [String] = [] }

    private let root = StudioTestSpace.root.appendingPathComponent("vs-news-\(UUID())")
    private let missing = "Some voice files are unavailable. Return them to VoiceData/references and reopen Shadow Studio. Your transcripts are saved."

    private func voice(_ name: String) -> VoiceReference {
        VoiceReference(id: UUID(), name: name, audioFilename: name + ".wav", transcript: "Words.", source: .imported,
            duration: 4, sampleRate: 48000, channels: 1, peakDb: -6, rmsDb: -9, clipped: false,
            trimStart: 0, trimEnd: 0, createdAt: Date())
    }

    private func newStore() -> (WorkspaceStore, Heard) {
        let store = WorkspaceStore(root: root), heard = Heard()
        store.announce = { heard.messages.append($0) }
        return (store, heard)
    }

    /// A library with one voice whose file is gone and one whose file isn't audio.
    private func prepareLibrary() async throws {
        let (store, _) = newStore()
        await store.openLibrary()
        let damaged = voice("damaged")
        store.references = [damaged, voice("gone")]
        store.selectedReferenceId = damaged.id
        try Data("not audio".utf8).write(to: store.audioURL(for: damaged))
        #expect(store.saveLibrary())
    }

    /// Shows the room, as selecting Voice does.
    private func show(_ store: WorkspaceStore, _ recorder: AudioRecorder, _ session: StudioSession,
                      _ defaults: UserDefaults) -> NSWindow {
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: 1160, height: 760),
                              styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: StudioRoot().environmentObject(store).environmentObject(recorder)
            .environmentObject(AudioPlayer()).environmentObject(session).defaultAppStorage(defaults))
        window.contentView = host
        window.orderFrontRegardless()
        host.layoutSubtreeIfNeeded()
        return window
    }

    private func wait(_ condition: () -> Bool) async throws {
        for _ in 0..<1500 where !condition() { try await Task.sleep(for: .milliseconds(20)) }
        // Anything said twice would follow at once.
        try await Task.sleep(for: .milliseconds(300))
    }

    @Test func theRoomSpeaksItsNewsOnce() async throws {
        defer { try? FileManager.default.removeItem(at: root) }
        try await prepareLibrary()
        let suite = StudioTestSpace.suite("vs-news")
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(true, forKey: "didOfferEngineSetup")
        let (store, heard) = newStore()
        let recorder = AudioRecorder(observeDevices: false), session = StudioSession(defaults: defaults)
        // Keep the draft of this test in its own folder.
        let autosave = DraftAutosave(file: DraftFile(url: root.appendingPathComponent("draft.json")))
        session.startDraftAutosave(store: store, autosave: autosave)
        defer { autosave.stop() }
        session.tab = .record
        var window = show(store, recorder, session, defaults)
        try await wait { !heard.messages.isEmpty }
        #expect(store.statusBanner == missing)
        #expect(heard.messages == [missing])

        heard.messages = []
        session.tab = .inspect
        try await wait { !heard.messages.isEmpty }
        #expect(heard.messages == ["Couldn’t read this audio. Check the original file or import it again."])

        heard.messages = []
        recorder.applyDeviceList([AudioInputDevice(id: 7, name: "Desk mic")], defaultID: 7)
        recorder.applyDeviceList([AudioInputDevice(id: 8, name: "Built-in")], defaultID: 8)
        try await wait { !heard.messages.isEmpty }
        #expect(heard.messages == [try #require(recorder.deviceNotice)])

        // Leaving and returning repeats nothing about the library.
        heard.messages = []
        session.tab = .record
        window.close()
        window = show(store, recorder, session, defaults)
        try await wait { true }
        #expect(heard.messages.isEmpty)
        window.close()
    }

    @Test func aLibraryThatCannotOpenIsSpoken() async throws {
        defer { try? FileManager.default.removeItem(at: root) }
        try await prepareLibrary()
        try Data("{".utf8).write(to: root.appendingPathComponent("VoiceData/library.json"))
        let (store, heard) = newStore()
        await store.openLibrary()
        // Nothing is said until the room is on screen.
        #expect(heard.messages.isEmpty)
        store.speakOpeningNews()
        store.speakOpeningNews()
        #expect(heard.messages == [try #require(store.libraryIssue)])
    }

    @Test func aRestoredDraftKeepsTheMissingFilesMessage() async throws {
        defer { try? FileManager.default.removeItem(at: root) }
        try await prepareLibrary()
        let file = DraftFile(url: root.appendingPathComponent("draft.json"))
        let draft = CreateSpeechDraft(script: "Hello", settings: SynthesisSettings(), voiceID: nil, editedAt: Date())
        #expect(try file.write(draft, replacing: nil))
        let (store, heard) = newStore()
        await store.openLibrary()
        let suite = StudioTestSpace.suite("vs-news")
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let session = StudioSession(defaults: defaults), autosave = DraftAutosave(file: file)
        defer { autosave.stop() }
        session.startDraftAutosave(store: store, autosave: autosave)
        #expect(store.statusBanner == missing + " Restored your Create Speech draft.")
        store.speakOpeningNews()
        #expect(heard.messages == [try #require(store.statusBanner)])

        // A draft that can't be saved is spoken once per problem.
        heard.messages = []
        session.script = "Hello again"
        try FileManager.default.removeItem(at: file.url)
        try FileManager.default.createDirectory(at: file.url, withIntermediateDirectories: false)
        #expect(!autosave.flush())
        #expect(!autosave.flush())
        #expect(heard.messages == ["Draft not saved. " + (try #require(session.draftSaveError))])
    }

    @Test func aCancelledTranscriptionIsSpoken() async throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let (store, heard) = newStore()
        await store.openLibrary()
        let voice = voice("good")
        try writeWAV(store.audioURL(for: voice), seconds: 4)
        store.references = [voice]
        store.selectedReferenceId = voice.id
        store.transcriber = { _ in
            try await Task.sleep(for: .seconds(60))
            return ""
        }
        store.autoTranscribeSelected()
        store.cancelTranscription()
        store.cancelTranscription()
        #expect(heard.messages == [try #require(store.statusBanner)])
    }

    /// A banner that nobody speaks is a gap for VoiceOver. Progress, which ends in "…", stays silent.
    /// A line that relies on another place to speak says so with "Spoken by".
    @Test func everyBannerIsSpoken() throws {
        let sources = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("Sources/VoiceShadows")
        var found = 0
        for file in try FileManager.default.contentsOfDirectory(at: sources, includingPropertiesForKeys: nil)
        where file.pathExtension == "swift" {
            let lines = try String(contentsOf: file, encoding: .utf8).components(separatedBy: "\n")
            for (index, line) in lines.enumerated() where line.contains(/(?:status|error)Banner = (?!nil)/) {
                found += 1
                let nearby = lines[max(0, index - 1)..<min(index + 8, lines.count)]
                if !line.contains("…\""), !nearby.contains(where: { $0.contains(/announce|Spoken by/) }) {
                    Issue.record("\(file.lastPathComponent):\(index + 1) \(line)")
                }
            }
        }
        #expect(found > 15)
    }
}
