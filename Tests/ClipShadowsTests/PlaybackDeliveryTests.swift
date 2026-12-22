import AVFoundation
import CoreImage
import Foundation
import StudioTestSupport
import Testing
@testable import ClipShadows

@Suite(.serialized, .hangGuard) @MainActor
struct PlaybackDeliveryTests {
    @Test func emptyLaunchNeedsNoPlayerClock() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root)
        editor.pause()
        editor.seek(to: 0)
        editor.schedulePreviewRebuild()
        #expect(editor.playbackObservers == nil)
        #expect(editor.rebuildTask == nil)
        editor.makeProject(Fixture.project())
        let first = try #require(editor.playbackObservers)
        editor.schedulePreviewRebuild()
        #expect(first === editor.playbackObservers)
        editor.rebuildTask?.cancel()
    }

    @Test func missingPreviewDoesNotStartShuttling() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: true)
        editor.edit("Setup", preview: false) { $0 = Fixture.project() }
        editor.seek(to: 2)
        editor.shuttle(forward: true)
        #expect(!editor.isPlaying)
        editor.shuttle(forward: false)
        #expect(editor.shuttleRate == 0)
        #expect(editor.playhead == 2)
    }

    @Test func missingSourceCanBeRestoredAfterPreviewFailure() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root)
        let picture = try fixture.still("Return", color: .red)
        var project = ClipProject()
        project.mediaPool = [picture]
        project.append(picture)
        editor.makeProject(project)
        await editor.rebuildTask?.value
        #expect(!editor.canPlayPreview)
        #expect(editor.errorBanner != nil)
        editor.errorBanner = nil
        try FileManager.default.copyItem(at: fixture.root.appending(path: picture.relativePath),
                                         to: editor.mediaDir.appending(path: picture.relativePath))
        editor.schedulePreviewRebuild()
        await editor.rebuildTask?.value
        #expect(editor.canPlayPreview)
        #expect(editor.errorBanner == nil)
    }

    /// Seek a real composed preview in bursts, then require a decoded
    /// picture at the final target. Do not time the clock label alone.
    @Test func rapidSeeksDeliverTheLastPicture() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root)
        editor.previewWidth = 320
        let video = try await fixture.video("Review", color: .blue, frames: 120)
        await editor.importFiles([fixture.root.appending(path: video.relativePath)], addToTimeline: true)
        await editor.rebuildTask?.value
        let item = try #require(editor.player.currentItem)
        let output = AVPlayerItemVideoOutput(pixelBufferAttributes: nil)
        item.add(output)
        defer { item.remove(output) }
        let count = min(1000, max(2, Int(ProcessInfo.processInfo.environment["CS_SEEK_BURSTS"] ?? "") ?? 3))
        var enqueue = [Double](), picture = [Double]()
        for burst in 0..<count {
            let start = ProcessInfo.processInfo.systemUptime
            for slot in 0..<120 { editor.seek(to: Double((slot * 37 + burst) % 117) / 30.0) }
            let target = CMTime(value: burst.isMultiple(of: 2) ? 75 : 15, timescale: 30)
            editor.seek(to: target.seconds)
            let issued = ProcessInfo.processInfo.systemUptime
            #expect(editor.playhead == target.seconds)
            try await output.verifyPicture(at: target, playingOn: editor.player)
            enqueue.append(1000 * (issued - start))
            picture.append(1000 * (ProcessInfo.processInfo.systemUptime - start))
        }
        print("Preview \(count) bursts of 121 seeks. Median submit ms", enqueue.sorted()[count / 2],
              "median picture ms", picture.sorted()[count / 2], "max picture ms", picture.max() ?? 0)
    }

    @Test func changingProjectsRetiresAQueuedSeekAndKeepsTheNewTarget() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root)
        let asset = try await fixture.video("Review", color: .blue, frames: 120)
        try FileManager.default.copyItem(at: fixture.root.appending(path: asset.relativePath),
                                         to: editor.mediaDir.appending(path: asset.relativePath))
        var first = ClipProject()
        first.mediaPool = [asset]
        first.append(asset)
        editor.makeProject(first)
        await editor.rebuildTask?.value
        let old = try #require(editor.player.currentItem)
        for i in 0..<120 { editor.seek(to: Double(i) / 30) }
        let obsolete = try #require(editor.playbackObservers?.seekTask)
        var second = ClipProject()
        second.mediaPool = [asset]
        second.append(asset)
        editor.makeProject(second)
        editor.seek(to: 1.5)
        await editor.rebuildTask?.value
        let staleFinished = await obsolete.value
        #expect(!staleFinished)
        let current = try #require(editor.player.currentItem)
        #expect(old !== current)
        #expect(editor.project.id == second.id)
        #expect(editor.playhead == 1.5)
        #expect(abs(editor.player.currentTime().seconds - 1.5) < 0.01)
        #expect(!editor.isPlaying && editor.player.rate == 0)
        #expect(editor.playbackObservers?.seekingItem == nil)
        #expect(editor.errorBanner == nil)
    }

    @Test func closingWithPendingSeeksReleasesTheEditorAndClock() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        weak var store: EditorStore?
        weak var observers: PlaybackObservers?
        do {
            let editor = EditorStore(root: fixture.root)
            let video = try await fixture.video("Review", color: .red, frames: 60)
            await editor.importFiles([fixture.root.appending(path: video.relativePath)], addToTimeline: true)
            await editor.rebuildTask?.value
            store = editor
            observers = editor.playbackObservers
            for i in 0..<120 { editor.seek(to: Double(i % 60) / 30) }
            try #require(observers?.seekingItem != nil)
        }
        let deadline = ContinuousClock.now + .seconds(5)
        while (store != nil || observers != nil) && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(store == nil)
        #expect(observers == nil)
    }

    @Test func reverseSurvivesRebuildAndStopsAtStart() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: true)
        let picture = try fixture.still("Sky", color: .red)
        await editor.importFiles([fixture.root.appending(path: picture.relativePath)], addToTimeline: true)
        await editor.rebuildTask?.value
        let old = try #require(editor.player.currentItem)
        editor.seek(to: 1.5)
        editor.shuttle(forward: false)
        editor.schedulePreviewRebuild()
        await editor.rebuildTask?.value
        let current = try #require(editor.player.currentItem)
        #expect(old !== current)
        NotificationCenter.default.post(name: .AVPlayerItemDidPlayToEndTime, object: old)
        #expect(editor.shuttleRate == -1)
        #expect(editor.player.rate <= 0)
        NotificationCenter.default.post(name: .AVPlayerItemDidPlayToEndTime, object: current)
        #expect(editor.playhead == 0)
        #expect(!editor.isPlaying)
        #expect(editor.reverseTask == nil)
        #expect(editor.player.rate == 0)
    }

    @Test func deliverySummaryUsesOnlyOverlappingContent() {
        var project = Fixture.project()
        project.clips[0].muted = true
        project.captions = [CaptionCue(id: UUID(), text: "Title", startTime: 5, endTime: 6)]
        let early = ExportWindow(project: project, range: 0..<5, fps: .fps24)
        #expect(!early.hasAudio)
        #expect(!early.hasCaptions)
        let late = ExportWindow(project: project, range: 5..<6, fps: .fps24)
        #expect(late.hasAudio)
        #expect(late.hasCaptions)
        project.clips[1].volume = 0
        let silent = ExportWindow(project: project, range: 6..<7, fps: .fps24)
        #expect(!silent.hasAudio)
        #expect(!silent.hasCaptions)
        let crossRate = ExportWindow(project: project, range: (3.0/30)..<(14.0/30), fps: .fps24)
        #expect(crossRate.duration == 0.375)
    }

    @Test func sidecarMatchesMovieAtDifferentExportRate() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let suite = StudioTestSpace.suite("PairedDelivery")
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let editor = EditorStore(root: fixture.root, previewEnabled: false, exportDefaults: defaults)
        let picture = try fixture.still("Sky", color: .blue)
        await editor.importFiles([fixture.root.appending(path: picture.relativePath)], addToTimeline: true)
        editor.edit("Captions") {
            $0.fps = .fps30
            $0.captions = [
                CaptionCue(id: UUID(), text: "Lead", startTime: 0.09, endTime: 0.099),
                CaptionCue(id: UUID(), text: "Body", startTime: 0.15, endTime: 0.8)
            ]
        }
        let movie = fixture.root.appending(path: "marked.mp4")
        let sidecar = fixture.root.appending(path: "marked.srt")
        let job = EditorStore.ExportJob(url: movie, codec: .h264, canvas: .hd1080p16x9, fps: .fps24, replace: false)
        editor.startExport([job], burnCaptions: false, range: (3.0/30)..<(14.0/30), sidecar: sidecar)
        await editor.exportTask?.value
        #expect(editor.errorBanner == nil)
        let duration = try await AVURLAsset(url: movie).load(.duration)
        #expect(abs(duration.seconds - 0.375) < 0.001)
        let cues = try SubtitleFile.parse(String(contentsOf: sidecar, encoding: .utf8))
        #expect(cues.map(\.text) == ["Lead", "Body"])
        #expect(cues.map(\.startTime) == [0.007, 0.067])
        #expect(cues.map(\.endTime) == [0.016, 0.375])
        editor.saveProject()
        #expect(editor.lastExport == [movie, sidecar])
        let reopened = EditorStore(root: fixture.root, previewEnabled: false, exportDefaults: defaults)
        #expect(reopened.project.id == editor.project.id)
        #expect(reopened.lastExport == [movie, sidecar])
        // Cancelling another delivery before it publishes must not erase this shortcut.
        reopened.startExport([job], burnCaptions: false, range: nil, sidecar: nil)
        reopened.cancelExport()
        await reopened.exportTask?.value
        #expect(reopened.lastExport == [movie, sidecar])
    }
}

extension AVPlayerItemVideoOutput {
    /// Require both the clock and the decoded presentation timestamp at the final target.
    @MainActor func verifyPicture(at target: CMTime, playingOn player: AVPlayer) async throws {
        func decoded(_ target: CMTime) -> Double? {
            guard hasNewPixelBuffer(forItemTime: target) else { return nil }
            if #available(macOS 26.0, *) {
                let (pixels, pts) = pixelBufferAndDisplayTime(forItemTime: target)
                return pixels == nil ? nil : pts.seconds
            }
            var pts = CMTime.invalid
            return copyPixelBuffer(forItemTime: target, itemTimeForDisplay: &pts) == nil ? nil : pts.seconds
        }
        let end = ContinuousClock.now + .seconds(8)
        while ContinuousClock.now < end {
            if abs(player.currentTime().seconds - target.seconds) < 0.01,
               let pts = decoded(target), abs(pts - target.seconds) <= 1.0 / 30 { return }
            try await Task.sleep(for: .milliseconds(5))
        }
        throw EditorError("No decoded frame at \(target.seconds) seconds")
    }
}
