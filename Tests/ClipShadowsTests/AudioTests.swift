import AVFoundation
import Foundation
import Testing
@testable import ClipShadows

@Suite(.hangGuard)
struct AudioTests {
    @Test func waveformAndSilenceRespectSourceTime() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let tone = try fixture.tone("spoken", duration: 3, silence: 1..<1.6)
        let url = fixture.root.appending(path: tone.relativePath)
        let analysis = try await AudioAnalysis.scan(url, start: 0.2, end: 2.8, threshold: -36, minimumPause: 0.55)
        #expect(analysis.peaks.count > 40 && analysis.peaks.count <= 4096)
        #expect((analysis.peaks.max() ?? 0) > 0.4)
        #expect(analysis.peaks.min() == 0)
        try #require(analysis.ranges.count == 2)
        #expect(abs(analysis.ranges[0].start - 0.2) < 0.001)
        #expect(abs(analysis.ranges[0].end - 1.08) < 0.051)
        #expect(abs(analysis.ranges[1].start - 1.52) < 0.051)
        #expect(abs(analysis.ranges[1].end - 2.8) < 0.001)
    }

    @Test func silentOrShortPausesAreSafe() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        for gap in [0.0..<2.0, 0.5..<0.9] {
            let track = try fixture.tone("sample-\(gap.lowerBound)", silence: gap)
            let result = try await AudioAnalysis.scan(fixture.root.appending(path: track.relativePath), start: 0, end: 2)
            #expect(result.ranges == [AudioSpan(start: 0, end: 2)])
        }
    }

    @Test @MainActor func reviewIsReversibleAndRejectsStaleResults() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        editor.edit("Set up") { $0 = Fixture.project() }
        let clip = editor.project.clips[0]
        let url = try #require(editor.resolveMediaURL(for: clip.mediaId))
        try Data("clip generation".utf8).write(to: url, options: .withoutOverwriting)
        let source = try AudioSource(url, duration: 10)
        let review = SilenceReview(projectID: editor.project.id, source: source, clip: clip,
                                   ranges: [.init(start: 2, end: 3), .init(start: 5, end: 7)])
        editor.silenceReview = review
        #expect(review.removed == 2)
        editor.applySilenceReview(review)
        #expect(editor.project.clips.count == 3)
        #expect(editor.project.clips.first(where: { $0.sourceEnd == 7 && $0.sourceStart == 2 })?.timelineStart == 3)
        let snapshot = editor.project
        editor.applySilenceReview(review)
        #expect(editor.project == snapshot)
        editor.undoManager.undo()
        #expect(editor.project.clips.first == clip)
    }

    @Test(arguments: [false, true]) @MainActor
    func reviewedCutsNeverApplyToDifferentAudio(relink: Bool) async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        _ = await editor.launchCleanup?.value
        defer { _ = editor.flush() }
        let original = try fixture.tone("paused", duration: 3, silence: 1..<2)
        let replacement = try fixture.tone("continuous", duration: 3)
        let replacementURL = fixture.root.appending(path: replacement.relativePath)
        await editor.importFiles([fixture.root.appending(path: original.relativePath)], addToTimeline: true)
        let clip = try #require(editor.project.clips.first)
        let asset = try #require(editor.media(for: clip.mediaId))
        let file = try #require(editor.resolveMediaURL(for: asset.id))
        editor.edit("Add a caption inside the pause", preview: false) {
            $0.captions = [CaptionCue(id: UUID(), text: "Keep this", startTime: 1.3, endTime: 1.7, linkedClipID: clip.id)]
        }
        editor.selectClip(clip.id)
        try #require(editor.flush())
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        try FileManager.default.setAttributes([.modificationDate: date], ofItemAtPath: file.path)
        editor.removeDeadAirOnSelectedClip()
        await editor.toolTask?.value
        let review = try #require(editor.silenceReview)
        try #require(review.ranges.count == 2 && review.removed > 0.7)

        if relink {
            await editor.relink(asset, to: replacementURL)
            try #require(editor.resolveMediaURL(for: asset.id) != file)
        } else {
            let bytes = try Data(contentsOf: replacementURL)
            try #require(try Data(contentsOf: file).count == bytes.count)
            try bytes.write(to: file, options: .atomic)
            try FileManager.default.setAttributes([.modificationDate: date], ofItemAtPath: file.path)
        }
        try #require(editor.project.clips.first == clip)
        let current = try #require(editor.resolveMediaURL(for: asset.id))
        let fresh = try await AudioAnalysis.scan(current, start: 0, end: 3)
        try #require(fresh.ranges.count == 1)
        let before = editor.project
        editor.applySilenceReview(review)
        #expect(editor.project.clips == before.clips, "Old cuts shortened replacement audio")
        #expect(editor.project.captions == before.captions, "Old cuts changed linked captions")
        #expect(editor.errorBanner != nil, "Explain why the audio needs a fresh review")
    }

    @Test @MainActor func abandonedPauseReviewCannotConsumeANewerDecision() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        _ = await editor.launchCleanup?.value
        defer { _ = editor.flush() }
        let tone = try fixture.tone("review-decision", duration: 3, silence: 1..<2)
        await editor.importFiles([fixture.root.appending(path: tone.relativePath)], addToTimeline: true)
        let clip = try #require(editor.project.clips.first)
        editor.selectClip(clip.id)
        editor.removeDeadAirOnSelectedClip()
        await editor.toolTask?.value
        let abandoned = try #require(editor.silenceReview)
        editor.silenceReview = nil
        editor.removeDeadAirOnSelectedClip()
        await editor.toolTask?.value
        let current = try #require(editor.silenceReview)
        let original = editor.project
        editor.applySilenceReview(abandoned)
        #expect(editor.project == original)
        #expect(editor.silenceReview?.id == current.id)
        #expect(abandoned.id != current.id)
        guard editor.project == original else { return }
        editor.applySilenceReview(current)
        #expect(editor.project.clips.count == 2)
        #expect(editor.silenceReview == nil)
        editor.undoManager.undo()
        #expect(editor.project.clips == original.clips)
        editor.applySilenceReview(current)
        #expect(editor.project.clips == original.clips, "Undo must not revive a spent confirmation")
    }

    #if DEBUG
    @Test @MainActor func aChangedRecordingCancelsThePendingReview() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        _ = await editor.launchCleanup?.value
        defer { _ = editor.flush() }
        let tone = try fixture.tone("before-decode", duration: 3, silence: 1..<2)
        await editor.importFiles([fixture.root.appending(path: tone.relativePath)], addToTimeline: true)
        let clip = try #require(editor.project.clips.first)
        let path = try #require(editor.resolveMediaURL(for: clip.mediaId))
        let original = try Data(contentsOf: path)
        let inode = try #require(FileManager.default.attributesOfItem(atPath: path.path)[.systemFileNumber] as? NSNumber)
        editor.selectClip(clip.id)
        AudioAnalysis.$didLoadTracks.withValue({
            // Replace the generation, retaining the complete WAV, so decoding can still succeed.
            try? original.write(to: path, options: .atomic)
        }) { editor.removeDeadAirOnSelectedClip() }
        await editor.toolTask?.value
        let changed = try #require(FileManager.default.attributesOfItem(atPath: path.path)[.systemFileNumber] as? NSNumber)
        try #require(inode != changed)
        #expect(editor.silenceReview == nil)
        #expect(editor.errorBanner != nil)
        #expect(editor.project.clips == [clip])
    }
    #endif

    @Test func generatedTimelineThumbnail() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let source = try await fixture.video("blue", color: .blue, frames: 6)
        let image = try await MediaPreviews.shared.thumbnail(for: source, url: fixture.root.appending(path: source.relativePath))
        #expect(image.width <= 320 && image.height <= 320)
    }

    @Test func previewCacheRechecksMediaLocationAfterAFileMoves() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let previews = MediaPreviews()
        let directory = fixture.root.appending(path: "Media", directoryHint: .isDirectory)
        let files = FileManager.default
        try files.createDirectory(at: directory, withIntermediateDirectories: true)
        let video = try await fixture.video("original", color: .blue, frames: 6)
        let tone = try fixture.tone("voice")
        for asset in [video, tone] {
            try files.copyItem(at: fixture.root.appending(path: asset.relativePath),
                               to: directory.appending(path: asset.relativePath))
        }
        let image = try await previews.thumbnail(for: video, in: directory, at: 0, look: nil)
        let peaks = try await previews.waveform(for: tone, in: directory)
        #expect(image.width > 0 && !peaks.isEmpty)

        // A valid preview is cached at each path. Neither may survive
        // a move that leaves a link outside the project's media directory.
        for asset in [video, tone] {
            let url = directory.appending(path: asset.relativePath)
            try files.removeItem(at: url)
            try files.createSymbolicLink(at: url, withDestinationURL: fixture.root.appending(path: asset.relativePath))
        }
        await #expect(throws: EditorError.self) {
            try await previews.thumbnail(for: video, in: directory, at: 0, look: nil)
        }
        await #expect(throws: EditorError.self) {
            try await previews.waveform(for: tone, in: directory)
        }
    }

    @Test func waveformScansAreBoundedAndSurviveWaiterCancellation() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let previews = MediaPreviews()
        let sounds = try (0..<12).map { try fixture.tone("bounded-\($0)", duration: 1.5) }
        try await withThrowingTaskGroup(of: [Float].self) { group in
            for sound in sounds {
                let url = fixture.root.appending(path: sound.relativePath)
                group.addTask { try await previews.waveform(for: sound, url: url) }
            }
            var count = 0
            for try await peaks in group {
                #expect((peaks.max() ?? 0) > 0.4)
                count += 1
            }
            #expect(count == sounds.count)
        }
        let peak = await previews.peakConcurrentScans
        #expect(peak >= 1 && peak <= MediaPreviews.maxConcurrentScans)

        // Two callers request the same uncached file; cancelling the first must not break the second.
        let shared = try fixture.tone("shared-cancel", duration: 2)
        let sharedURL = fixture.root.appending(path: shared.relativePath)
        let first = Task { try await previews.waveform(for: shared, url: sharedURL) }
        let second = Task { try await previews.waveform(for: shared, url: sharedURL) }
        first.cancel()
        let result = try await second.value
        #expect((result.max() ?? 0) > 0.4)
        _ = try? await first.value
    }
}
