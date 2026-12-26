import StudioTestSupport
import AppKit
import Foundation
import Testing
@testable import VoiceShadows

/// Draft autosave with a temporary draft file. Never touches the real Application Support folder.
@MainActor private struct DraftFixture {
    let root: URL
    let file: DraftFile
    let suite: String
    let defaults: UserDefaults
    let voice: VoiceReference

    init() throws {
        root = StudioTestSpace.root.appendingPathComponent("vs-draft-\(UUID())")
        file = DraftFile(url: root.appendingPathComponent("Support/CreateSpeechDraft.json"))
        suite = StudioTestSpace.suite("vs-draft")
        defaults = try #require(UserDefaults(suiteName: suite))
        voice = VoiceReference(id: UUID(), name: "Narrator", audioFilename: "narrator.wav", transcript: "Words.",
            source: .imported, duration: 4, sampleRate: 48000, channels: 1, peakDb: -6, rmsDb: -9,
            clipped: false, trimStart: 0, trimEnd: 0, createdAt: Date())
    }

    /// A launch: a fresh store and window session that share the draft file.
    func launch(delay: Duration = .milliseconds(150)) async throws -> (WorkspaceStore, StudioSession, DraftAutosave) {
        let store = WorkspaceStore(locations: .checkout(root.appendingPathComponent("Project")), defaults: defaults)
        await store.openLibrary()
        try #require(store.libraryReady)
        let other = VoiceReference(id: UUID(), name: "Other", audioFilename: "other.wav", transcript: "Other.",
            source: .imported, duration: 4, sampleRate: 48000, channels: 1, peakDb: -6, rmsDb: -9,
            clipped: false, trimStart: 0, trimEnd: 0, createdAt: Date())
        store.references = [other, voice]
        store.selectedReferenceId = other.id
        let session = StudioSession(defaults: defaults)
        let autosave = DraftAutosave(file: file, delay: delay)
        session.startDraftAutosave(store: store, autosave: autosave)
        return (store, session, autosave)
    }

    func waitForFile(_ condition: (CreateSpeechDraft?) -> Bool) async throws {
        let deadline = ContinuousClock.now + .seconds(30)
        while !condition(file.read()) && ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(20)) }
        try #require(condition(file.read()))
    }

    func cleanUp() {
        try? FileManager.default.removeItem(at: root)
        defaults.removePersistentDomain(forName: suite)
    }
}

@MainActor @Test func draftAutosavesAfterAPauseAndRestoresAtLaunch() async throws {
    let fixture = try DraftFixture()
    defer { fixture.cleanUp() }
    let (store, session, autosave) = try await fixture.launch()
    defer { autosave.stop() }
    #expect(store.statusBanner == nil, "Nothing to restore on first launch")
    session.script = "First words"
    session.script = "First words, then more — 你好"
    session.settings.temperature = 0.75
    session.settings.seedText = "42"
    store.selectedReferenceId = fixture.voice.id
    #expect(fixture.file.read() == nil, "The save waits for a pause in typing")
    try await fixture.waitForFile { $0 != nil }
    let saved = try #require(fixture.file.read())
    #expect(saved.script == "First words, then more — 你好")
    #expect(saved.settings.temperature == 0.75 && saved.settings.seedText == "42")
    #expect(saved.voiceID == fixture.voice.id)
    let permissions = try FileManager.default.attributesOfItem(atPath: fixture.file.url.path)[.posixPermissions] as? Int
    #expect(permissions == 0o600)

    // The next launch, as after a crash: nothing was flushed at quit.
    autosave.stop()
    let (restoredStore, restored, again) = try await fixture.launch()
    defer { again.stop() }
    #expect(restored.script == saved.script)
    #expect(restored.settings == saved.settings)
    #expect(restoredStore.selectedReferenceId == fixture.voice.id)
    #expect(restoredStore.statusBanner?.contains("Restored") == true)
    // Restoring is not an edit. It must not rewrite or move the saved draft forward.
    #expect(again.flush())
    #expect(fixture.file.read() == saved)
}

@MainActor @Test func draftIsSavedImmediatelyWhenTheAppResignsOrQuits() async throws {
    let fixture = try DraftFixture()
    defer { fixture.cleanUp() }
    let (store, session, autosave) = try await fixture.launch(delay: .seconds(60))
    defer { autosave.stop() }
    session.script = "Before switching apps"
    #expect(autosave.hasUnsavedChanges)
    NotificationCenter.default.post(name: NSApplication.willResignActiveNotification, object: NSApp)
    #expect(fixture.file.read()?.script == "Before switching apps")
    session.script = "Before quitting"
    #expect(!session.quitNeedsScriptDecision(in: store), "An autosaved draft needs no quit question")
    #expect(fixture.file.read()?.script == "Before quitting")
    session.script = "During termination"
    NotificationCenter.default.post(name: NSApplication.willTerminateNotification, object: NSApp)
    #expect(fixture.file.read()?.script == "During termination")
}

@MainActor @Test func explicitSaveOrDiscardClearsTheDraft() async throws {
    let fixture = try DraftFixture()
    defer { fixture.cleanUp() }
    let (store, session, autosave) = try await fixture.launch(delay: .seconds(60))
    defer { autosave.stop() }
    session.script = "Keep me in a file"
    #expect(autosave.flush())
    #expect(fixture.file.read() != nil)
    try session.writeScript(to: fixture.root.appendingPathComponent("script.txt"))
    #expect(fixture.file.read() == nil)
    #expect(!autosave.hasUnsavedChanges)
    #expect(!session.quitNeedsScriptDecision(in: store))

    session.script = "Throw me away"
    #expect(autosave.flush())
    session.discardDraft()
    #expect(session.script.isEmpty)
    #expect(fixture.file.read() == nil)
    // Clearing the text by hand also leaves nothing to restore.
    session.script = "Typed"
    #expect(autosave.flush())
    session.script = "  \n"
    #expect(autosave.flush())
    #expect(fixture.file.read() == nil)
}

@MainActor @Test func olderDraftNeverReplacesANewerOne() async throws {
    let fixture = try DraftFixture()
    defer { fixture.cleanUp() }
    let (store, session, autosave) = try await fixture.launch(delay: .seconds(60))
    defer { autosave.stop() }
    session.script = "Typed here a while ago"
    // Another copy of VoiceShadows saved later words in the meantime.
    let newer = CreateSpeechDraft(script: "Newer words", settings: SynthesisSettings(), voiceID: nil,
                                  editedAt: Date().addingTimeInterval(60))
    #expect(try fixture.file.write(newer))
    #expect(!autosave.flush())
    #expect(fixture.file.read() == newer)
    #expect(session.quitNeedsScriptDecision(in: store), "Unsaved words still get the quit question")
    let older = CreateSpeechDraft(script: "Old", settings: SynthesisSettings(), voiceID: nil, editedAt: Date())
    #expect(try !fixture.file.write(older))
    #expect(try !fixture.file.write(nil, replacing: older))
    #expect(fixture.file.read() == newer)
}

@MainActor @Test func failedAutosaveKeepsTheQuitQuestion() async throws {
    let fixture = try DraftFixture()
    defer { fixture.cleanUp() }
    // A regular file where the folder should be makes every write fail.
    try FileManager.default.createDirectory(at: fixture.root, withIntermediateDirectories: true)
    try Data().write(to: fixture.file.url.deletingLastPathComponent())
    let (store, session, autosave) = try await fixture.launch(delay: .seconds(60))
    defer { autosave.stop() }
    session.script = "Nowhere to go"
    #expect(!autosave.flush())
    #expect(autosave.lastError != nil)
    #expect(session.quitNeedsScriptDecision(in: store))
}

@MainActor @Test func draftDoesNotReplaceTextAlreadyInTheEditor() async throws {
    let fixture = try DraftFixture()
    defer { fixture.cleanUp() }
    let saved = CreateSpeechDraft(script: "From disk", settings: SynthesisSettings(), voiceID: nil, editedAt: Date())
    try fixture.file.write(saved)
    let store = WorkspaceStore(locations: .checkout(fixture.root.appendingPathComponent("Project")), defaults: fixture.defaults)
    await store.openLibrary()
    let session = StudioSession(defaults: fixture.defaults)
    session.script = "Already typing"
    let autosave = DraftAutosave(file: fixture.file, delay: .seconds(60))
    defer { autosave.stop() }
    #expect(!autosave.start(session: session, store: store))
    #expect(session.script == "Already typing")
    #expect(fixture.file.read() == saved)
}

/// A draft this version can't decode, damaged on disk or written by a newer VoiceShadows with
/// settings it doesn't know, is set aside rather than overwritten or deleted.
@MainActor @Test(arguments: ["{\"version\":1,\"script\":\"Half a dra", #"{"version":2,"script":"Future words","settings":{"preset":"Whisper"},"editedAt":"2030-01-01T00:00:00Z"}"#])
func unreadableDraftIsSetAsideNotReplaced(contents: String) async throws {
    let fixture = try DraftFixture()
    defer { fixture.cleanUp() }
    try FileManager.default.createDirectory(at: fixture.file.url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try Data(contents.utf8).write(to: fixture.file.url)
    let (store, session, autosave) = try await fixture.launch(delay: .seconds(60))
    defer { autosave.stop() }
    #expect(session.script.isEmpty, "Nothing readable to restore")
    #expect(store.statusBanner == nil)
    session.script = "New words"
    #expect(autosave.flush(), "\(autosave.lastError ?? "")")
    #expect(fixture.file.read()?.script == "New words")
    let aside = fixture.file.url.deletingLastPathComponent().appendingPathComponent("CreateSpeechDraft-unreadable.json")
    #expect(try String(contentsOf: aside, encoding: .utf8) == contents)
    // Clearing the editor removes only the readable draft.
    session.script = ""
    #expect(autosave.flush())
    #expect(fixture.file.read() == nil)
    #expect(FileManager.default.fileExists(atPath: aside.path))
}

/// A folder that becomes read-only, for example on a locked volume, fails the save and keeps the
/// quit question. Once it is writable again the next save succeeds and clears the error.
@MainActor @Test func autosaveRecoversWhenTheFolderBecomesWritableAgain() async throws {
    let fixture = try DraftFixture()
    defer { fixture.cleanUp() }
    let folder = fixture.file.url.deletingLastPathComponent()
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let (store, session, autosave) = try await fixture.launch(delay: .seconds(60))
    defer { autosave.stop() }
    try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: folder.path)
    defer { try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: folder.path) }
    session.script = "Kept in memory"
    #expect(!autosave.flush())
    #expect(autosave.lastError != nil)
    #expect(session.quitNeedsScriptDecision(in: store))
    try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: folder.path)
    #expect(autosave.flush())
    #expect(autosave.lastError == nil)
    #expect(fixture.file.read()?.script == "Kept in memory")
    #expect(!session.quitNeedsScriptDecision(in: store))
    let mode = try FileManager.default.attributesOfItem(atPath: fixture.file.url.path)[.posixPermissions] as? Int
    #expect(mode == 0o600)
}

@MainActor @Test(arguments: [true, false])
func draftCleanupDoesNotDeleteFolders(atDraft: Bool) throws {
    let fixture = try DraftFixture()
    defer { fixture.cleanUp() }
    let file = fixture.file
    let folder = atDraft ? file.url : file.unreadableURL
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let other = folder.appending(path: "Keep this.txt")
    try Data("Unrelated".utf8).write(to: other)
    if atDraft {
        #expect(throws: (any Error).self) { _ = try file.write(nil) }
    } else {
        try Data("Broken".utf8).write(to: file.url)
        let next = CreateSpeechDraft(script: "Current", settings: SynthesisSettings(), voiceID: nil, editedAt: Date())
        #expect(try file.write(next))
    }
    #expect((try? String(contentsOf: other, encoding: .utf8)) == "Unrelated")
}

@MainActor @Test func draftKeepsDifferentUnreadableCopiesAndNewerSchemas() throws {
    let fixture = try DraftFixture()
    defer { fixture.cleanUp() }
    let file = fixture.file
    let folder = file.url.deletingLastPathComponent()
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let original = Data("Unrelated older backup".utf8)
    try original.write(to: file.unreadableURL)
    let damaged = Data("Broken".utf8)
    let future = CreateSpeechDraft(version: 2, script: "A readable shape from the future", settings: SynthesisSettings(),
                                   voiceID: nil, editedAt: .distantPast)
    let bytes = try JSONEncoder().encode(future)
    for data in [damaged, bytes] {
        try data.write(to: file.url)
        #expect(file.read() == nil)
        let next = CreateSpeechDraft(script: "Current", settings: SynthesisSettings(), voiceID: nil, editedAt: Date())
        #expect(try file.write(next))
        #expect(file.read() == next)
    }
    let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
    let kept = files.compactMap { try? Data(contentsOf: $0) }
    #expect(kept.contains(original))
    #expect(kept.contains(damaged))
    #expect(kept.contains(bytes))
}

@MainActor @Test func draftNeverFollowsForeignLinks() throws {
    let fixture = try DraftFixture()
    defer { fixture.cleanUp() }
    let file = fixture.file
    try FileManager.default.createDirectory(at: file.url.deletingLastPathComponent(), withIntermediateDirectories: true)
    let foreign = fixture.root.appending(path: "Other.json")
    let other = CreateSpeechDraft(script: "Not from this library", settings: SynthesisSettings(), voiceID: nil,
                                  editedAt: .distantPast)
    let bytes = try JSONEncoder().encode(other)
    try bytes.write(to: foreign)
    try FileManager.default.createSymbolicLink(at: file.url, withDestinationURL: foreign)
    #expect(file.read() == nil)
    #expect(throws: (any Error).self) { _ = try file.write(other) }
    #expect(throws: (any Error).self) { _ = try file.write(nil) }
    #expect(try Data(contentsOf: foreign) == bytes)
    #expect((try? FileManager.default.destinationOfSymbolicLink(atPath: file.url.path)) == foreign.path)
}

@MainActor @Test func draftCanBeEditedAfterTheClockMovesBack() async throws {
    let fixture = try DraftFixture()
    defer { fixture.cleanUp() }
    let later = CreateSpeechDraft(script: "Before clock correction", settings: SynthesisSettings(), voiceID: nil,
                                  editedAt: Date().addingTimeInterval(3600))
    #expect(try fixture.file.write(later))
    let (store, session, save) = try await fixture.launch(delay: .seconds(60))
    defer { save.stop() }
    #expect(session.script == later.script)
    session.script = "After clock correction"
    #expect(save.flush())
    #expect(fixture.file.read()?.script == session.script)
    #expect(!session.quitNeedsScriptDecision(in: store))
}

@MainActor @Test func draftCannotOverwriteAnotherSessionsEarlierSave() async throws {
    let fixture = try DraftFixture()
    defer { fixture.cleanUp() }
    let (store, session, save) = try await fixture.launch(delay: .seconds(60))
    defer { save.stop() }
    let other = CreateSpeechDraft(script: "Different session", settings: SynthesisSettings(), voiceID: nil,
                                 editedAt: .distantPast)
    #expect(try fixture.file.write(other))
    session.script = "My changes"
    #expect(!save.flush())
    #expect(save.hasUnsavedChanges)
    #expect(session.draftSaveError?.contains("Save Script") == true)
    #expect(session.quitNeedsScriptDecision(in: store))
    try session.writeScript(to: fixture.root.appending(path: "Manual.txt"))
    #expect(session.draftSaveError == nil)
    #expect(try String(contentsOf: fixture.root.appending(path: "Manual.txt"), encoding: .utf8) == "My changes")
    #expect(fixture.file.read() == other)
}

@MainActor @Test func draftWithExcessiveLengthRemainsRecoverable() async throws {
    let fixture = try DraftFixture()
    defer { fixture.cleanUp() }
    let file = fixture.file
    try FileManager.default.createDirectory(at: file.url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try Data([1]).write(to: file.url)
    let output = try FileHandle(forWritingTo: file.url)
    let length: UInt64 = 33 * 1024 * 1024
    try output.truncate(atOffset: length)
    try output.close()
    let (store, session, save) = try await fixture.launch(delay: .seconds(60))
    defer { save.stop() }
    #expect(session.script.isEmpty)
    session.script = "Another script"
    #expect(session.quitNeedsScriptDecision(in: store))
    #expect(save.hasUnsavedChanges)
    let info = try file.url.resourceValues(forKeys: [.fileSizeKey])
    #expect(info.fileSize == Int(length))
    #expect(!FileManager.default.fileExists(atPath: file.unreadableURL.path))
}

@MainActor @Test func draftSameTimestampCannotReplaceAChangedRevision() async throws {
    let fixture = try DraftFixture()
    defer { fixture.cleanUp() }
    let original = CreateSpeechDraft(script: "A", settings: SynthesisSettings(), voiceID: nil, editedAt: Date())
    try #require(try fixture.file.write(original))
    let (store, session, save) = try await fixture.launch(delay: .seconds(60))
    defer { save.stop() }
    var changed = original
    changed.script = "B"
    try #require(try fixture.file.write(changed, replacing: original))
    session.script = "C"
    #expect(!save.flush())
    #expect(session.quitNeedsScriptDecision(in: store))
    session.discardDraft()
    #expect(fixture.file.read() == changed)
}

@MainActor @Test func draftPreservesByteDistinctSpellingAfterAnotherWindowSaves() throws {
    let fixture = try DraftFixture()
    defer { fixture.cleanUp() }
    let old = CreateSpeechDraft(script: "café", settings: SynthesisSettings(), voiceID: nil, editedAt: Date())
    try #require(try fixture.file.write(old))
    var newer = old
    newer.script = "cafe\u{301}"
    try #require(try fixture.file.write(newer, replacing: old))
    #expect(try !fixture.file.write(nil, replacing: old))
    let retained = try #require(fixture.file.read())
    #expect(retained.script.utf8.elementsEqual(newer.script.utf8))
}

@MainActor @Test func draftQuitOffersSaveForChangedSpellingAfterAnExport() async throws {
    let fixture = try DraftFixture()
    defer { fixture.cleanUp() }
    let (store, session, save) = try await fixture.launch(delay: .seconds(60))
    defer { save.stop() }
    session.script = "café"
    let export = fixture.root.appending(path: "Explicit.txt")
    try session.writeScript(to: export)
    #expect(!session.quitNeedsScriptDecision(in: store))

    let other = CreateSpeechDraft(script: "Another window", settings: SynthesisSettings(),
                                  voiceID: nil, editedAt: Date())
    try #require(try fixture.file.write(other))
    session.script = "cafe\u{301}"
    #expect(session.quitNeedsScriptDecision(in: store))
    #expect(save.hasUnsavedChanges)
    #expect(fixture.file.read() == other)
    try session.writeScript(to: export)
    let saved = try Data(contentsOf: export)
    #expect(saved.elementsEqual(session.script.utf8))
    #expect(!session.quitNeedsScriptDecision(in: store))
    #expect(fixture.file.read() == other)
}

@MainActor @Test(arguments: [false, true])
func draftAutosaveProtectsTextAlreadyEnteredAtStartup(existing: Bool) async throws {
    let fixture = try DraftFixture()
    defer { fixture.cleanUp() }
    let store = WorkspaceStore(locations: .checkout(fixture.root.appending(path: "Project")), defaults: fixture.defaults)
    await store.openLibrary()
    try #require(store.libraryReady)
    let session = StudioSession(defaults: fixture.defaults)
    session.script = "Text entered while the library opened — cafe\u{301}."
    let prior = CreateSpeechDraft(script: "Another window", settings: SynthesisSettings(), voiceID: nil, editedAt: Date())
    if existing { try #require(try fixture.file.write(prior)) }
    let save = DraftAutosave(file: fixture.file, delay: .seconds(60))
    defer { save.stop() }
    session.startDraftAutosave(store: store, autosave: save)
    #expect(session.quitNeedsScriptDecision(in: store) == existing)
    if existing {
        #expect(fixture.file.read() == prior)
        #expect(save.hasUnsavedChanges)
        #expect(session.draftSaveError?.contains("Save Script") == true)
        let exported = fixture.root.appending(path: "Saved.txt")
        try session.writeScript(to: exported)
        #expect(try Data(contentsOf: exported).elementsEqual(session.script.utf8))
        #expect(fixture.file.read() == prior)
        #expect(!session.quitNeedsScriptDecision(in: store))
    } else {
        let snapshot = try #require(fixture.file.read())
        #expect(snapshot.script.utf8.elementsEqual(session.script.utf8))
        #expect(!save.hasUnsavedChanges)
    }
}
