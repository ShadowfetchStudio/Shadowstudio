import Foundation
import StudioKit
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
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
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
}
