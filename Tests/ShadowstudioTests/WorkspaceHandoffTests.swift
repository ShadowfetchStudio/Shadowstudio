#if DEBUG
import AppKit
import AVFoundation
import StudioTestSupport
import Testing
import XCTest
@testable import Shadowstudio
@testable import ClipShadows
@testable import SnapShadows
@testable import StreamShadows
@testable import VoiceShadows
@testable import WireShadows
@testable import VideoShadows
@testable import VideoShadowsUI

/// Exercised by scripts/workflows.sh in two processes sharing a disposable library.
/// The controllers, import bridge, story database and editor are the application's.
@MainActor
struct WorkspaceHandoffTests {
    private struct NoCredentials: StreamKeyStorage, WidgetAddressStorage {
        func loadStreamKey(for platform: StreamingPlatform) -> String { "" }
        func load(account: String) -> String { "" }
        func saveStreamKey(_ key: String, for platform: StreamingPlatform) -> OSStatus { errSecInteractionNotAllowed }
        func save(_ key: String, account: String) -> OSStatus { errSecInteractionNotAllowed }
        func delete(account: String) -> OSStatus { errSecInteractionNotAllowed }
    }

    private func waitUntil(_ ready: () async throws -> Bool) async throws {
        let limit = ContinuousClock.now + .seconds(20)
        while try await !ready() {
            try #require(ContinuousClock.now < limit, "Controller did not settle within 20 seconds")
            try await Task.sleep(for: .milliseconds(40))
        }
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["STUDIO_WORKFLOW_ROOT"] != nil))
    func workspaceHandoffs() async throws {
        let env = ProcessInfo.processInfo.environment
        let path = try #require(env["STUDIO_WORKFLOW_ROOT"])
        let phase = try #require(env["STUDIO_WORKFLOW_PHASE"])
        try #require(phase == "new" || phase == "returning")
        try #require(path.hasPrefix("/") && URL(fileURLWithPath: path).lastPathComponent.hasPrefix("studio-rooms."))
        for (key, folder) in ["CLIPSHADOWS_ROOT": "edit", "WIRESHADOWS_HOME": "wire", "VIDEOSHADOWS_HOME": "download",
                              "VOICESHADOWS_ROOT": "voice", "HOME": "home", "CFFIXED_USER_HOME": "home"] {
            try #require(env[key] == path + "/" + folder)
        }
        try #require(SnapShadows.AppDelegate.isTesting)
        // The first phase leaves Wire's settings for the second.
        if phase == "returning" { StudioTestSpace.removeAtExit(suite: AppPaths.bundleId) }
        _ = NSApplication.shared
        let defaults = try #require(UserDefaults(suiteName: StudioTestSpace.suite("studio.workflow")))
        let space = Workspace {
            let keys = NoCredentials()
            return BroadcastDesk(model: StreamViewModel(defaults: defaults, keychain: keys,
                                              serverKeychain: keys, browserKeychain: keys))
        }
        do {
            try await run(space, folder: URL(fileURLWithPath: path).appending(path: phase), phase: phase)
        } catch {
            await space.downloads?.shutdown()
            await space.broadcast?.shutdown()
            throw error
        }
        await space.downloads?.shutdown()
        await space.broadcast?.shutdown()
    }

    private func run(_ space: Workspace, folder: URL, phase: String) async throws {
        let first = phase == "new"
        let editor = space.editor.store
        let projectID = space.editor.projectID
        let intro = editor.project.mediaPool.count
        try #require(intro == (first ? 0 : 4))
        try #require(editor.project.captions.count == (first ? 0 : 1))
        try #require(space.room == .edit && space.downloads == nil && space.news == nil && space.voice == nil &&
                     space.capture == nil && space.broadcast == nil)
        let headline = "Weather desk · \(phase) ☀"
        for room in [Room.capture, .voice, .stream, .download, .wire] {
            let before = editor.project
            let start = ContinuousClock.now
            space.select(room)
            try #require(space.room == room)
            if first {
                await space.transfer()
                try #require(space.issue != nil && space.room == room && editor.project == before)
                space.issue = nil
            }
            let source: URL?
            switch room {
            case .capture:
                let file = folder.appending(path: "Still.png")
                if first {
                    space.capture?.seedSavedImage(file)
                } else {
                    space.capture?.seedSavedImage(folder.appending(path: "Other.png"))
                    space.capture?.seedRecentCapture(file)
                    await space.transfer(capture: folder.appending(path: "Removed.png"))
                    try #require(space.issue != nil && space.room == .capture && editor.project == before)
                    space.issue = nil
                }
                source = file
            case .stream:
                let file = folder.appending(path: "Local.mov")
                let broadcast = try #require(space.broadcast?.model)
                #expect(!space.menuVisible)
                broadcast.recordingState = .recording(startedAt: Date(), fileURL: file)
                try await waitUntil { space.menuVisible && space.broadcastStatus.title == "REC" }
                broadcast.recordingState = .paused(accumulated: 1, fileURL: file)
                try await waitUntil { space.broadcastStatus.title == "PAUSED" }
                broadcast.recordingState = .idle
                try await waitUntil { !space.menuVisible }
                let start = Date().addingTimeInterval(-60)
                broadcast.streamState = .live(startedAt: start)
                broadcast.requestMenuStop { false }
                #expect(!broadcast.confirmingStreamStop)
                broadcast.requestMenuStop { space.select(.stream) }
                #expect(broadcast.pendingStopStart == start)
                broadcast.streamState = .idle
                broadcast.requestMenuStop { Issue.record("A stale Stop must be ignored"); return true }
                #expect(broadcast.streamState == .idle && !broadcast.confirmingStreamStop)
                broadcast.lastRecordingURL = file
                source = file
            case .voice:
                let desk = try #require(space.voice)
                try #require(desk.safeToSnapshot)
                await desk.store.openLibrary()
                try #require(desk.store.libraryReady)
                try #require(desk.store.generatedClips.count == (first ? 0 : 1))
                if !first {
                    let previous = try #require(desk.store.generatedClips.first)
                    try #require(previous.scriptText == "new")
                    let stored = try #require(desk.store.playableClipURL(previous))
                    let original = folder.deletingLastPathComponent().appending(path: "new/Tone.wav")
                    #expect(try Data(contentsOf: stored) == Data(contentsOf: original))
                }
                let settings = SynthesisSettings().resolved(isMP3: false, randomSeed: 15)
                let clip = GeneratedClip(id: UUID(), referenceId: UUID(), referenceName: "Synthetic", scriptText: phase,
                    audioFilename: "\(phase).wav", duration: 2, presetLabel: settings.preset.rawValue,
                    createdAt: Date(), settings: settings)
                let file = desk.store.audioURL(for: clip)
                try #require(file.standardizedFileURL.path.hasPrefix(folder.deletingLastPathComponent().path + "/voice/"))
                try FileManager.default.copyItem(at: folder.appending(path: "Tone.wav"), to: file)
                desk.store.generatedClips.insert(clip, at: 0)
                try #require(desk.store.saveLibrary())
                let reopened = VoiceShadows.WorkspaceStore()
                await reopened.openLibrary()
                try #require(reopened.libraryReady)
                #expect(reopened.generatedClips.map(\.id) == desk.store.generatedClips.map(\.id))
                #expect(reopened.playableClipURL(clip) == file)
                desk.session.selectedClipID = clip.id
                source = file
            case .download:
                let desk = try #require(space.downloads)
                let engine = try #require(desk.model.engine)
                try await engine.start()
                await desk.model.importBundles(from: folder.appending(path: "library"))
                try await waitUntil {
                    await desk.model.refreshJobs()
                    return desk.model.jobs.contains { $0.id == phase }
                }
                desk.model.selectedJobs = [phase]
                source = try await desk.selection()
                try #require(source?.lastPathComponent == "Clip.mp4")
            case .wire:
                let session = try #require(space.news?.session)
                let settings = WireShadows.SettingsStore.shared
                settings.autoRefresh = false
                settings.agentsEnabled = false
                settings.bridgeEnabled = false
                if first { session.start() } else { session.check() }
                let reader = try #require(session.reader)
                try await waitUntil { !reader.engine.isRestoring }
                let story = WireShadows.Article(id: phase, desk: .breaking, title: headline,
                    url: "https://example.invalid/" + phase, source: "Local fixture", published: Date(),
                    summary: "", tweet: "", tweetChars: 0, hashtags: [], extra: [:])
                let ingested = try reader.engine.stories.ingest([story])
                reader.navigate(.search)
                reader.filters.text = phase
                try await waitUntil { !reader.loading && reader.items.contains { $0.article.title == headline } }
                reader.select(reader.items.first { $0.article.title == headline }?.id)
                try #require(space.news?.headline() == headline)
                // A menu click must use the right reader even after leaving Wire.
                settings.showMenuExtra = false
                #expect(!space.showWireMenu)
                settings.showMenuExtra = true
                #expect(space.showWireMenu)
                settings.menuHeadlines = true
                reader.engine.articles = ingested
                try await waitUntil { !reader.engine.menuHeadlines.isEmpty }
                let item = try #require(reader.engine.menuHeadlines.first)
                space.select(.edit)
                try #require(space.select(.wire))
                reader.openHeadline(item.id)
                try await waitUntil { !reader.loading && reader.section == .today && reader.selected?.id == item.id }
                try #require(space.news?.headline() == headline)
                settings.menuHeadlines = false
                reader.engine.refreshHeadlines()
                #expect(reader.engine.menuHeadlines.isEmpty)
                source = nil
            case .edit: throw CocoaError(.fileReadUnknown)
            }
            let selected = ContinuousClock.now
            await space.transfer(capture: room == .capture && !first ? source : nil)
            let end = ContinuousClock.now
            try #require(space.issue == nil, "\(room) failed \(space.issue ?? "")")
            try #require(space.room == .edit && !space.transferring && editor.project.id == projectID)
            try #require(!editor.hasUnsavedChanges && !editor.saveFailed)
            try #require(space.editor.flush())
            let copy = EditorStore(previewEnabled: false)
            try #require(copy.project.id == projectID)
            // Project files encode ISO 8601 dates to whole seconds.
            var assets = editor.project.mediaPool
            try #require(assets.count == copy.project.mediaPool.count)
            for i in assets.indices {
                let date = copy.project.mediaPool[i].addedAt
                try #require(abs(assets[i].addedAt.timeIntervalSince(date)) < 1)
                assets[i].addedAt = date
            }
            try #require(copy.project.mediaPool == assets)
            try #require(copy.project.captions == editor.project.captions && copy.project.clips == editor.project.clips)
            if let source {
                try #require(copy.project.mediaPool.count == before.mediaPool.count + 1)
                let asset = try #require(copy.project.mediaPool.first { item in !before.mediaPool.contains { $0.id == item.id } })
                let destination = try #require(copy.resolveMediaURL(for: asset.id))
                try #require(destination != source && copy.project.clips.contains { $0.mediaId == asset.id })
                #expect(try Data(contentsOf: destination) == Data(contentsOf: source))
            } else {
                #expect(copy.project.captions.count == before.captions.count + 1)
                #expect(copy.project.captions.contains { $0.text == headline })
            }
            print("HANDOFF \(phase) \(room) prep_ms=\(start.duration(to: selected) / .milliseconds(1)) transfer_ms=\(selected.duration(to: end) / .milliseconds(1))")
        }
        // Simulate a delayed permission dialog, without touching either device.
        let model = try #require(space.broadcast?.model)
        let prior = model.hasMicPermission
        let request = try #require(model.requestPermission(.microphone) { kind in
            #expect(kind == .audio)
            model.shuttingDown = true
            return !prior
        })
        #expect(model.requestPermission(.microphone) { _ in Issue.record("Duplicate dialog"); return false } == nil)
        await request.value
        #expect(model.shuttingDown && model.hasMicPermission == prior)
        #expect(model.requestPermission(.camera) { _ in Issue.record("Dialog during shutdown"); return false } == nil)
        model.shuttingDown = false
    }
}
#endif
