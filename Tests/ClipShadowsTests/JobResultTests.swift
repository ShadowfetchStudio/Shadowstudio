import Foundation
import StudioKit
import StudioTestSupport
import SwiftUI
import Synchronization
import Testing
@testable import ClipShadows

/// Each finished or failed job speaks once. An export also keeps the Mac awake until it ends.
@Suite(.serialized, .hangGuard)
@MainActor
struct JobResultTests {
    private final class Log { var spoken: [String] = [] }
    private final class Awake: Sendable {
        let counts = Mutex((begun: 0, ended: 0))
        var system: IdleSleepAssertion.System {
            .init(begin: { _ in self.counts.withLock { $0.begun += 1 }; return NSObject() },
                  end: { _ in self.counts.withLock { $0.ended += 1 } })
        }
        var values: [Int] { counts.withLock { [$0.begun, $0.ended] } }
    }

    private func editor(_ fixture: Fixture, _ log: Log, _ awake: Awake = Awake()) -> EditorStore {
        let editor = EditorStore(root: fixture.root, previewEnabled: false, exportDefaults: StudioTestSpace.makeDefaults())
        editor.announcer = StudioAnnouncer { log.spoken.append($0) }
        editor.idleSleep = awake.system
        var project = ClipProject()
        project.canvas = .hd1080p16x9
        project.captions = [CaptionCue(id: UUID(), text: "Hello", startTime: 0, endTime: 0.5)]
        editor.makeProject(project)
        return editor
    }

    private func job(_ url: URL, in editor: EditorStore) -> EditorStore.ExportJob {
        .init(url: url, codec: .h264, canvas: editor.project.canvas, fps: editor.project.fps, replace: false)
    }

    @Test func exportsSpeakOnceAndLetTheMacSleepAgain() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let log = Log(), awake = Awake()
        let editor = editor(fixture, log, awake)
        #expect(awake.values == [0, 0])

        let movie = fixture.root.appending(path: "Movie.mp4")
        editor.startExport([job(movie, in: editor)], burnCaptions: true, range: nil, sidecar: nil)
        #expect(awake.values == [1, 0])
        await editor.exportTask?.value
        #expect(log.spoken == ["Saved Movie.mp4"], "no progress is spoken")
        #expect(awake.values == [1, 1])

        log.spoken = []
        // The file is already there, so this one fails.
        editor.startExport([job(movie, in: editor)], burnCaptions: true, range: nil, sidecar: nil)
        await editor.exportTask?.value
        #expect(log.spoken.count == 1 && log.spoken.first?.hasPrefix("Export failed.") == true, "\(log.spoken)")
        #expect(awake.values == [2, 2])

        log.spoken = []
        editor.startExport([job(fixture.root.appending(path: "Cancelled.mp4"), in: editor)], burnCaptions: true, range: nil, sidecar: nil)
        let task = editor.exportTask
        editor.cancelExport()
        await task?.value
        #expect(log.spoken == ["Export cancelled"])
        #expect(awake.values == [3, 3])
    }

    @Test func importsSpeakOnce() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let log = Log()
        let editor = editor(fixture, log)
        let tone = try fixture.tone("Tone")
        let good = fixture.root.appending(path: tone.relativePath)
        let bad = fixture.root.appending(path: "Notes.mov")
        try Data("no".utf8).write(to: bad)

        await editor.importFiles([good], addToTimeline: true)
        #expect(log.spoken.count == 1 && log.spoken.first?.hasPrefix("Imported") == true, "\(log.spoken)")
        log.spoken = []
        await editor.importFiles([bad], addToTimeline: true)
        #expect(log.spoken.count == 1 && log.spoken.first?.hasPrefix("Couldn’t import Notes.mov") == true, "\(log.spoken)")
        log.spoken = []
        await editor.importFiles([good, bad], addToTimeline: true)
        #expect(log.spoken.count == 1, "\(log.spoken)")
        #expect(log.spoken.first?.contains("Couldn’t import Notes.mov") == true && log.spoken.first?.contains("Imported") == true)
    }

    @Test func toolsSpeakOnceAndNeverRepeatAnOldResult() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let log = Log()
        let editor = editor(fixture, log)
        editor.beginTool("Working…") { editor.statusBanner = "Added 3 captions" }
        await editor.toolTask?.value
        #expect(log.spoken == ["Added 3 captions"])
        editor.beginTool("Working…") { throw EditorError("No speech was found. Try again.") }
        await editor.toolTask?.value
        #expect(log.spoken == ["Added 3 captions", "No speech was found. Try again."])
        // This tool opens a sheet instead of leaving a message.
        editor.beginTool("Working…") {}
        await editor.toolTask?.value
        #expect(log.spoken.count == 2)
        editor.beginTool("Working…") { throw CancellationError() }
        await editor.toolTask?.value
        #expect(log.spoken.last == "Cancelled" && log.spoken.count == 3)
    }

    /// Edit retries a failed save after every change. Say so once, and again only for a new failure.
    @Test func aFailedSaveSpeaksOnceUntilASaveWorks() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let log = Log()
        let editor = editor(fixture, log)
        let url = try #require(editor.revision?.url)
        let away = url.appendingPathExtension("away")
        for round in 1...2 {
            try FileManager.default.moveItem(at: url, to: away)
            for change in 1...3 {
                editor.edit("Rename") { $0.name = "Round \(round) change \(change)" }
                #expect(!editor.flush())
            }
            #expect(editor.saveFailed)
            #expect(log.spoken.count == round && log.spoken.last?.hasPrefix("Couldn’t save changes.") == true, "\(log.spoken)")
            // A later job speaks only for itself.
            editor.beginTool("Working…") { _ = editor.flush(); editor.statusBanner = "Done" }
            await editor.toolTask?.value
            #expect(log.spoken.last == "Done")
            log.spoken.removeLast()
            try FileManager.default.moveItem(at: away, to: url)
            #expect(editor.flush() && !editor.saveFailed)
        }
        #expect(log.spoken.count == 2)
    }

    /// Problems that are not the end of a job were silent too.
    @Test func otherProblemsSpeakOnce() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let log = Log()
        let editor = editor(fixture, log)
        func spoken(_ action: () -> Void) -> [String] { log.spoken = []; action(); return log.spoken }
        #expect(spoken { editor.removeDeadAirOnSelectedClip() } == ["Select a clip with sound to find pauses."])
        #expect(spoken { editor.generateAutoCaptions() } == ["Select a clip with sound to transcribe."])
        #expect(spoken { editor.splitSelectedOrPlayhead() } == ["Move the playhead inside a clip to split it."])
        #expect(spoken { _ = editor.allowedOutput(editor.mediaDir) } == ["Choose a destination outside the library’s media folder."])
        let missing = spoken { editor.openProject(fixture.root.appending(path: "Missing.json")) }
        #expect(missing.count == 1 && missing[0].hasPrefix("Couldn’t open the project."), "\(missing)")
        // The same problem inside a job is not repeated when the job ends.
        log.spoken = []
        editor.beginTool("Working…") { editor.openProject(fixture.root.appending(path: "Missing.json")) }
        await editor.toolTask?.value
        #expect(log.spoken.count == 1, "\(log.spoken)")
    }

    /// Every message shown as a problem must go through the one place that speaks it.
    @Test func noProblemIsShownWithoutBeingSpoken() throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: "Sources/ClipShadows")
        var silent: [String: Int] = [:]
        for file in try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) where file.pathExtension == "swift" {
            for line in try String(contentsOf: file, encoding: .utf8).components(separatedBy: "\n")
            where line.contains("errorBanner = ") && !line.contains("errorBanner = nil") {
                silent[file.lastPathComponent, default: 0] += 1
            }
        }
        // EditorStore: two launch problems, spoken when Edit appears, and failed saves.
        // EditorSmartTools: `fail` itself. The others are job endings, spoken by `announceResult`.
        #expect(silent == ["EditorStore.swift": 3, "EditorSmartTools.swift": 2, "EditorImport.swift": 3, "EditorExport.swift": 2])
    }

    @Test func aProblemAtLaunchIsSpokenWhenEditAppears() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let first = EditorStore(root: fixture.root, previewEnabled: false, exportDefaults: StudioTestSpace.makeDefaults())
        first.makeProject(Fixture.project())
        try Data("{".utf8).write(to: try #require(first.revision?.url))
        let log = Log()
        let editor = EditorStore(root: fixture.root, previewEnabled: false, exportDefaults: StudioTestSpace.makeDefaults())
        editor.announcer = StudioAnnouncer { log.spoken.append($0) }
        let window = await HostedWindow.show(ClipShadowsRootView().environmentObject(editor), size: CGSize(width: 1300, height: 850))
        defer { window.close() }
        await window.settle(0.3)
        #expect(log.spoken == ["Couldn’t open the last project. Open Projects to check for a previous save."])
    }
}
