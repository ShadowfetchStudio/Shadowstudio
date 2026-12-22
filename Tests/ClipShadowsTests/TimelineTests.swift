import Foundation
import Testing
@testable import ClipShadows

@Suite(.hangGuard)
struct TimelineTests {
    @Test func placementFindsTheNearestLegalGapWithOverlapsAndTies() {
        var clips = Fixture.project(count: 43).clips
        for i in clips.indices {
            clips[i].track = i.isMultiple(of: 4) ? .videoOverlay : .videoMain
            clips[i].timelineStart = 2.5 * Double((i * 29) % 63)
            clips[i].speed = i.isMultiple(of: 3) ? 2 : 1
        }
        // Every endpoint falls on this half-second grid. Enumerate all
        // admissible positions independently of the placement algorithm.
        for index in [0, 1, 3, 11, 24, 41] {
            let clip = clips[index]
            let plan = TimelinePlacement(clip, in: clips)
            let legal = (0...340).map { Double($0) / 2 }.filter { start in
                !clips.contains { other in
                    other.id != clip.id && other.track == clip.track
                        && start < other.timelineEnd && start + clip.timelineDuration > other.timelineStart
                }
            }
            for i in -4...330 {
                let target = Double(i) / 2
                let expected = legal.min { abs($0 - target) < abs($1 - target) }
                #expect(plan.nearest(to: target) == expected)
            }
        }
        var wall = clips[1]
        wall.timelineStart = 0
        wall.sourceStart = 0
        wall.sourceEnd = ClipProject.maximumDuration
        let full = TimelinePlacement(clips[11], in: [wall])
        #expect(full.nearest(to: -1) == ClipProject.maximumDuration)
        let empty = TimelinePlacement(clips[11], in: [])
        #expect(empty.nearest(to: .infinity) == ClipProject.maximumDuration - clips[11].timelineDuration)
    }

    @Test @MainActor func placementPreviewInvalidatesWhenANeighborChanges() throws {
        let f = try Fixture()
        defer { f.cleanUp() }
        let editor = EditorStore(root: f.root, previewEnabled: false)
        let project = Fixture.project(count: 3)
        editor.makeProject(project)
        let first = project.clips[0]
        #expect(editor.previewStart(for: first, near: 4) == 0)
        editor.edit("Remove adjacent clip", preview: false) { $0.clips.remove(at: 1) }
        #expect(editor.previewStart(for: first, near: 4) == 4)
        editor.undoManager.undo()
        #expect(editor.previewStart(for: first, near: 4) == 0)
        #expect(editor.previewStart(for: project.clips[1], near: 4) == 5)
    }

    @Test func trimPreviewDefersLinkedCaptionChangesUntilCommit() {
        var project = Fixture.project(count: 3)
        let clip = project.clips[1]
        let cue = CaptionCue(id: UUID(), text: "Line", startTime: 5.5, endTime: 9.5, linkedClipID: clip.id)
        project.captions = [cue]
        let fromLeft = project.trimmed(clip, asset: project.mediaPool[0], edge: .start, to: 6)
        let fromRight = project.trimmed(clip, asset: project.mediaPool[0], edge: .end, to: 8)
        #expect(fromLeft.timelineStart == 6 && fromRight.timelineEnd == 8)
        #expect(project.clips[1] == clip && project.captions == [cue])
        project.trim(clip.id, edge: .start, to: 6)
        #expect(project.clips[1] == fromLeft)
        #expect(project.captions.first?.startTime == 6)
        project.trim(clip.id, edge: .end, to: 8)
        #expect(project.clips[1].sourceEnd == fromRight.sourceEnd)
        #expect(project.captions.first?.endTime == 8)
    }

    /// Render-independent cost of snapping and previewing pointer events.
    /// Report the first lookup separately from the warmed measurements.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["CS_DRAG_PROBE"] == "1"))
    @MainActor func dragPreviewTimings() throws {
        for count in [1_000, 5_000, 14_400] {
            for step in [1, 433] {
                let f = try Fixture()
                defer { f.cleanUp() }
                let editor = EditorStore(root: f.root, previewEnabled: false)
                var project = Fixture.project(count: count)
                for i in project.clips.indices {
                    let start = Double((i * step) % count) * 3
                    project.clips[i].timelineStart = start
                    project.clips[i].sourceEnd = 3
                    project.captions.append(CaptionCue(id: UUID(), text: "Line", startTime: start,
                                                       endTime: start + 0.75, linkedClipID: project.clips[i].id))
                }
                project.captions.sort { $0.startTime < $1.startTime }
                editor.makeProject(project)
                try #require(editor.project.id == project.id)
                let clip = project.clips[count / 2]
                for move in [false, true] {
                    var samples = [Double](), checksum = 0.0
                    for i in 0..<110 {
                        let pointer = move ? Double((i * 577) % count) * 3 + 1.875 : clip.timelineEnd + Double(i % 23) / 30
                        let start = ContinuousClock.now
                        let time = editor.project.snap(pointer, threshold: 7 / 48, excluding: clip.id, playhead: 2.5)
                        if move {
                            checksum += editor.previewStart(for: clip, near: time)
                        } else {
                            checksum += editor.project.trimmed(clip, asset: project.mediaPool[0], edge: .end, to: time).timelineEnd
                        }
                        samples.append(start.duration(to: .now) / .milliseconds(1))
                    }
                    let warm = samples.dropFirst(10).sorted()
                    print("DRAG \(move ? "move" : "trim") cuts=\(count) step=\(step) first_ms=\(samples[0]) " +
                          "median_ms=\(warm[50]) p95_ms=\(warm[94]) max_ms=\(warm[99]) checksum=\(checksum)")
                }
                #expect(editor.project.clips == project.clips && editor.project.captions == project.captions)
            }
        }
    }

    @Test func snappingPreservesPriorityAndIgnoresTheDraggedItem() {
        var project = Fixture.project()
        let cue = CaptionCue(id: UUID(), text: "Note", startTime: 1, endTime: 3)
        project.captions = [cue]
        project.markers = [TimelineMarker(time: 2, name: "Cut")]
        // Equidistant targets and a cut shared by two clips.
        #expect(project.snap(1.5, threshold: 0.5, playhead: 1) == 2)
        #expect(project.snap(4, threshold: 1, playhead: 3) == 3)
        #expect(project.snap(4, threshold: 1) == 5)
        #expect(project.snap(5.06, threshold: 0.1, excluding: project.clips[0].id) == 5)
        #expect(project.snap(9.96, threshold: 0.1, excluding: project.clips[1].id) == project.frame(9.96))
        #expect(project.snap(3.04, threshold: 0.1) == 3)
        #expect(project.snap(3.04, threshold: 0.1, excluding: cue.id) == project.frame(3.04))
        #expect(project.snap(.nan, threshold: 0.1) == 0)
    }

    /// Each clip's context menu enables Move Earlier and Move Later. Asking `neighbor(of:)` for
    /// every clip scanned the whole timeline per clip, so opening 5,000 clips took 18 seconds of
    /// layout. Track start bounds answer the same question for every clip in one pass.
    @Test func startBoundsAgreeWithNeighbors() {
        var rng = SplitMix(seed: 7)
        for round in 0..<40 {
            var project = Fixture.project(count: 0)
            for track in TrackKind.allCases {
                var time = 0.0
                for _ in 0..<Int(rng.next() % 6) {
                    time += Double(rng.next() % 4)
                    project.clips.append(TimelineClip(id: UUID(), mediaId: UUID(), name: "c", track: track,
                                                      timelineStart: time, sourceStart: 0, sourceEnd: 1))
                    time += 1
                }
            }
            project.clips.shuffle(using: &rng)
            let bounds = ClipProject.startBounds(of: project.clips)
            for clip in project.clips {
                let range = try! #require(bounds[clip.track])
                #expect((project.neighbor(of: clip, forward: false) != nil) == (clip.timelineStart > range.lowerBound), "round \(round)")
                #expect((project.neighbor(of: clip, forward: true) != nil) == (clip.timelineStart < range.upperBound), "round \(round)")
            }
        }
    }

    @Test func splitPreservesRetimeAndOutsideFades() throws {
        var project = Fixture.project()
        project.clips[0].speed = 2
        project.clips[0].fadeIn = 0.3
        project.clips[0].fadeOut = 0.2
        project.clips[0].transitionIn = .zoomPunch
        let id = project.clips[0].id
        #expect(project.split(id, at: 0) == nil)
        let splitID = project.split(id, at: 1.002)
        let right = try #require(splitID)
        #expect(project.clips[1].id == right)
        #expect(project.clips[1].sourceStart == 4)
        #expect(project.clips[0].fadeOut == 0)
        #expect(project.clips[1].fadeIn == 0)
        #expect(project.clips[1].transitionIn == .cut)
        #expect(project.clips[1].timelineEnd == 2.5)
    }

    @Test func trimAndRetimeRespectLaneAndGaps() {
        var project = Fixture.project(count: 3)
        project.clips[1].timelineStart = 5.5
        project.clips[2].track = .audioVoice
        var clip = project.clips[0]
        clip.speed = 0.5
        project.updateClip(clip)
        #expect(project.clips[1].timelineStart == 10.5)
        #expect(project.clips[2].timelineStart == 10)
        project.trim(clip.id, edge: .start, to: 2)
        #expect(project.clips[0].sourceStart == 3)
        #expect(project.clips[0].timelineStart == 2)
        project.trim(clip.id, edge: .end, to: 300)
        #expect(project.clips[0].timelineEnd <= project.clips[1].timelineStart)
        project.trim(clip.id, edge: .start, to: -5)
        #expect(project.clips[0].timelineStart == 0)
        project.removeClip(clip.id, ripple: true)
        #expect(project.clips[0].timelineStart == 0)
        #expect(project.clips[1].timelineStart == 10)
    }

    @Test func markerNavigationAndSnapping() {
        var project = Fixture.project()
        project.addMarker(at: 2.003)
        project.addMarker(at: 2)
        project.addMarker(at: 6.4)
        #expect(project.markers.count == 2)
        #expect(project.snap(1.95, threshold: 0.1) == 2)
        #expect(project.snap(4.96, threshold: 0.1) == 5)
        #expect(project.snap(4.84, threshold: 0.1) == 4.833333333333333)
        #expect(project.markerTime(from: 2, forward: true) == 6.4)
        #expect(project.markerTime(from: 2, forward: false) == nil)
        #expect(project.markerTime(from: 9, forward: false) == 6.4)
    }

    @Test func moveDoesNotOverwriteOtherClips() {
        var project = Fixture.project()
        let id = project.clips[0].id
        project.move(id, to: 3.2)
        #expect(project.clips[0].timelineStart == 0)
        project.move(id, to: 11.002)
        #expect(project.clips[0].timelineStart == 11)
        project.move(id, to: -100)
        #expect(project.clips[0].timelineStart == 0)
    }

    @Test func shortClipsAndTimecode() {
        var project = Fixture.project(count: 1)
        project.clips[0].sourceEnd = 2.04
        #expect(abs(project.totalDuration - 0.04) < 0.0001)
        #expect(TimecodeFormatter.format(.infinity) == "00:00:00:00")
        #expect(TimecodeFormatter.format(59.9999) == "00:01:00:00")
        #expect(TimecodeFormatter.parse("00:01:00:12", fps: 24) == 60.5)
        #expect(TimecodeFormatter.parse("1:60:00", fps: 30) == nil)
    }

    /// Go to Timecode reads a time the way the region writes it, and always accepts a period.
    @Test func timecodeFollowsTheRegion() {
        let english = Locale(identifier: "en_US"), german = Locale(identifier: "de_DE")
        #expect(TimecodeFormatter.parse("4.5", fps: 30, locale: english) == 4.5)
        #expect(TimecodeFormatter.parse("4,5", fps: 30, locale: german) == 4.5)
        #expect(TimecodeFormatter.parse("4.5", fps: 30, locale: german) == 4.5)
        // A comma groups thousands in English, so it is not guessed.
        #expect(TimecodeFormatter.parse("4,5", fps: 30, locale: english) == nil)
        for locale in [english, german] {
            #expect(TimecodeFormatter.parse(" 12 ", fps: 30, locale: locale) == 12)
            #expect(TimecodeFormatter.parse(".5", fps: 30, locale: locale) == 0.5)
            #expect(TimecodeFormatter.parse("00:01:00:12", fps: 24, locale: locale) == 60.5)
            #expect(TimecodeFormatter.parse("90:00", fps: 30, locale: locale) == 5400)
            for text in ["", ".", "0x10", "1e3", "-1", "+1", "inf", "nan", "1.2.3", "1,2.3", "1:0x1", "1:1e1", "1:60", "1:60:00", "0:00:00:30"] {
                #expect(TimecodeFormatter.parse(text, fps: 30, locale: locale) == nil, "\(text)")
            }
        }
    }

    @Test func shiftFollowingKeepsLinkedCaptionsValid() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let library = try ProjectLibrary(root: fixture.root)
        var project = Fixture.project(count: 2)
        // A caption linked to clip 1 whose span falls before the negative shift must never
        // produce an inverted (endTime <= startTime) cue that fails project validation.
        let clip1 = project.clips[1]
        project.captions = [
            CaptionCue(id: UUID(), text: "Early", startTime: 0.5, endTime: 2.0, linkedClipID: clip1.id),
            CaptionCue(id: UUID(), text: "Partial", startTime: 4.0, endTime: 6.5, linkedClipID: clip1.id),
            CaptionCue(id: UUID(), text: "Normal", startTime: 6.0, endTime: 7.5, linkedClipID: clip1.id)
        ]
        project.removeClip(project.clips[0].id, ripple: true)
        try library.validate(project)
        #expect(project.captions.map(\.text) == ["Partial", "Normal"])
        #expect(project.captions[0].startTime == 0)
        #expect(abs(project.captions[0].endTime - 1.5) < 0.0001)
    }
}
