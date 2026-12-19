import AppKit
import Combine
import Observation
import Synchronization
import SwiftUI
import Testing
@testable import ClipShadows

@Suite(.serialized, .hangGuard)
struct StudioTests {
    @Test @MainActor func timelineQueriesFollowMutationAndUndo() throws {
        let f = try Fixture()
        defer { f.cleanUp() }
        let store = EditorStore(root: f.root, previewEnabled: false)
        store.makeProject(Fixture.project(count: 1000))
        store.seek(to: 2)
        let start = ContinuousClock.now
        var matches = 0
        for i in 0..<120 {
            store.seek(to: Double(i * 5 + 2))
            for _ in 0..<10 where store.canSplit && store.hasTimeline { matches += 1 }
        }
        print("Timeline queries", start.duration(to: .now))
        #expect(matches == 1200)
        store.edit("Remove") { $0.clips.removeAll() }
        #expect(!store.hasTimeline && !store.canSplit)
        store.undoManager.undo()
        #expect(store.hasTimeline && store.canSplit)
        store.seek(to: 5)
        #expect(!store.canSplit)
    }

    @Test @MainActor func frameStepsUpdateReadersWithoutRepublishingTheDocument() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let store = EditorStore(root: fixture.root, previewEnabled: false)
        store.makeProject(Fixture.project(count: 1000))
        store.seek(to: 0)
        let document = Mutex(0)
        let clock = Mutex(0)
        let token = store.objectWillChange.sink { document.withLock { $0 += 1 } }
        defer { token.cancel() }
        for index in 1...180 {
            withObservationTracking {
                _ = store.clock(store.playhead)
            } onChange: {
                clock.withLock { $0 += 1 }
            }
            store.stepFrame(delta: 1)
            #expect(store.canSplit == (index != 150))
        }
        #expect(store.playhead == 6)
        #expect(clock.withLock { $0 } == 180)
        #expect(document.withLock { $0 } == 0)
        store.splitSelectedOrPlayhead()
        #expect(document.withLock { $0 } > 0)
        #expect(store.project.clips.count == 1001)
        #expect(!store.canSplit)
        store.undoManager.undo()
        #expect(store.playhead == 6 && store.canSplit)
    }

    @Test @MainActor func jumpToTimecodeRecoversWithoutLosingPosition() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let store = EditorStore(root: fixture.root, previewEnabled: false)
        store.makeProject(Fixture.project())
        store.seek(to: 1)
        store.togglePlay()
        store.showingTimecode = true
        for invalid in ["00:00:04:30", "00:00:99:15", "-1", "10.1", "nan", ""] {
            #expect(!store.goToTimecode(invalid))
            #expect(store.showingTimecode && store.isPlaying && store.playhead == 1)
        }
        #expect(store.goToTimecode("00:00:04:29"))
        #expect(!store.showingTimecode && !store.isPlaying && store.canSplit)
        #expect(store.clock(store.playhead) == "00:00:04:29")
        store.stepFrame(delta: 1)
        #expect(!store.canSplit && store.clipRangeTarget == store.project.clips[1])
        #expect(store.goToTimecode("5.5"))
        #expect(store.splitTarget == store.project.clips[1])
        #expect(store.goToTimecode("10"))
        #expect(store.playhead == store.timelineDuration && !store.canSplit)
    }

    @Test @MainActor func laneContentIgnoresPlaybackButTracksEdits() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let store = EditorStore(root: fixture.root, previewEnabled: false)
        store.makeProject(Fixture.project(count: 1000))
        let initial = TimelineLaneState(store)
        store.seek(to: 28)
        store.togglePlay()
        #expect(initial == TimelineLaneState(store))
        store.pause()
        store.selectClip(store.project.clips[2].id)
        let selected = TimelineLaneState(store)
        #expect(selected != initial)
        store.selectedClip?.name = "Changed"
        #expect(selected != TimelineLaneState(store))
        store.undoManager.undo()
        #expect(TimelineLaneState(store).clips == selected.clips)
        store.insertCaption()
        #expect(TimelineLaneState(store).captions.count == 1)
    }

    @Test @MainActor func timelineSlotsStayBoundAcrossPansAndReleaseOffscreenIDs() {
        let clips = Fixture.project(count: 1_000).clips
        let cache = TimelineSlots<TimelineClip>()
        var previous = [UUID: Int]()
        for offset in [0, 1, 60, 12, 754, 755, 880, 25, 0] {
            var window = Array(clips[offset..<(offset + 120)])
            if offset.isMultiple(of: 2) { window.reverse() }
            let cells = cache.cells(for: window, on: .videoMain)
            #expect(cells.map(\.item) == window)
            #expect(Set(cells.map(\.id)) == Set(0..<120))
            for cell in cells {
                if let prior = previous[cell.item.id] { #expect(cell.id == prior) }
            }
            previous = Dictionary(uniqueKeysWithValues: cells.map { ($0.item.id, $0.id) })
            _ = cache.cells(for: [], on: .audioMusic)
        }
        #expect(cache.cells(for: [], on: .videoMain).isEmpty)
        #expect(cache.cells(for: [clips[49]], on: .videoMain).first?.id == 0)
        // Even a malformed document must not hand duplicate IDs to ForEach.
        let duplicate = cache.cells(for: [clips[49], clips[49]], on: .videoMain)
        #expect(duplicate.map(\.id) == [0, 1])
    }

    @Test func indexedLanesPreserveClipOrderAndOverlapsAtPageEdges() {
        let ordered = Fixture.project(count: 257).clips
        var mixed = ordered
        for i in mixed.indices {
            mixed[i].track = TrackKind.allCases[i % TrackKind.allCases.count]
            mixed[i].timelineStart = Double((i * 71) % 97)
            mixed[i].speed = i.isMultiple(of: 3) ? 0.5 : 2
        }
        for clips in [[], ordered, mixed] {
            let index = TimelineClipIndex(clips)
            #expect(index.starts == ClipProject.startBounds(of: clips))
            for zoom in [0.01, 1, 8, 500] {
                for start in [0.0, 0.5, 3, 64, 97, 319.99, 320, 640, 1_280, 1_285] {
                    let viewport = TimelineViewport(left: start * zoom, width: 924, zoom: zoom)
                    for track in TrackKind.allCases {
                        let expected = clips.filter {
                            $0.track == track && viewport.visible($0.timelineStart, $0.timelineEnd)
                        }
                        #expect(index.visible(on: track, in: viewport) == expected)
                    }
                }
            }
        }
    }

    @Test @MainActor func indexedLanesFollowEditsUndoAndProjectReplacement() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let store = EditorStore(root: fixture.root, previewEnabled: false)
        store.makeProject(Fixture.project(count: 128))
        let viewport = TimelineViewport(left: 3200, width: 50, zoom: 10)
        func visible() -> [TimelineClip] {
            store.timelineClipIndex.visible(on: .videoMain, in: viewport)
        }
        let before = visible()
        #expect(before.count == 1)
        store.seek(to: 322)
        store.splitSelectedOrPlayhead()
        #expect(visible().count == 2)
        store.undoManager.undo()
        #expect(visible() == before)
        store.makeProject(Fixture.project(count: 1))
        #expect(visible().isEmpty)
    }

    @Test @MainActor func waveformReuseFollowsVisibleSamplesAndTheirSource() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let project = Fixture.project()
        let full = TimelineViewport(left: 0, width: 800, zoom: 8)
        let original = project.clips[0]
        let slice = WaveformSlice(original, in: full)
        // The next cut repeats the same source interval with a new UUID.
        #expect(slice == WaveformSlice(project.clips[1], in: full))
        let asset = project.mediaPool[0]
        let row = Waveform(asset: asset, directory: fixture.root, slice: slice)
        var other = asset
        other.id = UUID()
        #expect(row != Waveform(asset: other, directory: fixture.root, slice: slice))
        #expect(row != Waveform(asset: asset, directory: fixture.root.appending(path: "copy"), slice: slice))

        let peaks: [Float] = [0, 0, 0.04, 0.09, 0.16, 0.25, 0.36, 0.49, 0, 0]
        func value(_ segment: WaveformSlice, at x: Double) -> Double {
            segment.amplitude(at: x, peaks: peaks, sourceDuration: 10)
        }
        #expect(abs(value(slice, at: 0) - 0.2) < 0.0001)
        let cropped = WaveformSlice(original, in: TimelineViewport(left: 8, width: 16, zoom: 8))
        #expect(cropped != slice)
        #expect(abs(value(cropped, at: 0) - 0.3) < 0.0001)
        #expect(abs(value(cropped, at: 0.5) - 0.4) < 0.0001)
        var clip = original
        clip.sourceStart += 1
        clip.sourceEnd += 1
        let trimmed = WaveformSlice(clip, in: full)
        #expect(trimmed != slice)
        #expect(abs(value(trimmed, at: 0) - 0.3) < 0.0001)
        clip.speed = 2
        let fast = WaveformSlice(clip, in: full)
        #expect(fast != trimmed)
        #expect(abs(value(fast, at: 0.4) - 0.5) < 0.0001)
        clip.volume = 0.5
        let quiet = WaveformSlice(clip, in: full)
        #expect(quiet != fast)
        #expect(abs(value(quiet, at: 0.4) - 0.25) < 0.0001)
        clip.fadeIn = 1
        clip.fadeOut = 1
        let faded = WaveformSlice(clip, in: full)
        #expect(faded != quiet)
        #expect(value(faded, at: 0) == 0)
        #expect(value(faded, at: 1) == 0)
        #expect(abs(value(faded, at: 0.4) - 0.25) < 0.0001)
    }

    @Test func shortTimelineItemsUseSeparateControlsWhenTheyOverlapOrCanBeTrimmed() {
        let viewport = TimelineViewport(left: 0, width: 924, zoom: 8)
        func cue(_ start: Double, _ end: Double) -> CaptionCue {
            CaptionCue(id: UUID(), text: "A", startTime: start, endTime: end)
        }
        func grouped(_ items: [CaptionCue]) -> Bool {
            viewport.canGroup(items, start: \.startTime, end: \.endTime)
        }
        #expect(!grouped([]))
        #expect(grouped([cue(0, 5.25), cue(5.25, 9), cue(12, 13)]))
        #expect(!grouped([cue(0, 5.26)]))
        #expect(!grouped([cue(0, 5), cue(4, 7)]))
        #expect(!grouped([cue(5, 7), cue(0, 4)]))
        // The minimum two-point hit width can overlap a neighbor even
        // when the actual time intervals do not intersect.
        #expect(!grouped([cue(0, 0.1), cue(0.1, 0.2)]))
        #expect(grouped([cue(0, 0.1), cue(0.25, 0.3)]))
    }

    @Test @MainActor func scrollingKeepsTheLastSeekDuringAPendingZoom() {
        let scroll = TimelineScroll()
        var position = ScrollPosition(x: 0)
        // A real 1,000-cut project moved from shot 481 at 2 pt/s to shot
        // 968 at 1 pt/s before AppKit reported the intermediate bounds.
        scroll.update(7_238)
        let original = scroll.window(available: 924, contentWidth: 16_018, zoom: 2)
        #expect(scroll.containsPlayhead(7_746, available: 924))
        scroll.move(to: 3_850 - 0.44 * 924, position: &position)
        #expect(!scroll.containsPlayhead(7_746, available: 924))
        #expect(scroll.containsPlayhead(3_850, available: 924))
        #expect(scroll.window(available: 924, contentWidth: 16_018, zoom: 2) == original)
        // The second request supersedes the first. A later manual pan
        // must take precedence again, including fractional positions.
        scroll.move(to: 7_097, position: &position)
        #expect(scroll.containsPlayhead(7_746, available: 924))
        #expect(!scroll.containsPlayhead(3_850, available: 924))
        scroll.update(3_443.5)
        #expect(scroll.left == 3_443.5)
        #expect(!scroll.containsPlayhead(7_746, available: 924))
        #expect(scroll.containsPlayhead(3_850, available: 924))
    }

    @Test @MainActor func scrollingKeepsEveryPixelInViewWithoutRebuildingEveryFrame() {
        let scroll = TimelineScroll()
        let invalidations = Mutex(0)
        func observeWindow() {
            withObservationTracking {
                _ = scroll.window(available: 924, contentWidth: 12_000, zoom: 8)
            } onChange: {
                invalidations.withLock { $0 += 1 }
            }
        }
        observeWindow()
        for pixel in 0..<180 { scroll.update(Double(pixel) + 0.25) }
        #expect(scroll.left == 179.25)
        #expect(invalidations.withLock { $0 } == 0)
        scroll.update(180)
        #expect(invalidations.withLock { $0 } == 1)

        for left in [0.0, 179.75, 180, 360, 11_076, 3_012, 1.5, 0] {
            scroll.update(left)
            let window = scroll.window(available: 924, contentWidth: 12_000, zoom: 8)
            #expect(window.left <= left)
            #expect(window.left + window.width >= left + 924)
            #expect(window.width <= 924 + 240)
            #expect(window.left + window.width <= 12_000)
            #expect(window.visible(left / 8, (left + 1) / 8))
            #expect(window.visible((left + 923) / 8, (left + 924) / 8))
        }
        scroll.update(11_076)
        let fitted = scroll.window(available: 924, contentWidth: 924, zoom: 0.05)
        #expect(fitted.left == 0 && fitted.width == 924)
    }

    @Test func panningOnlyChangesTheDrawingBoundsOfClippedItems() {
        for zoom in [0.25, 1.0, 2.0, 8.0, 48.0, 127.5] {
            let before = TimelineViewport(left: 160, width: 960, zoom: zoom)
            let after = TimelineViewport(left: 340, width: 960, zoom: zoom)
            let first = 400 / zoom, last = 510 / zoom
            #expect(before.forItem(from: first, to: last, timelineWidth: 2_000)
                    == after.forItem(from: first, to: last, timelineWidth: 2_000))
            for window in [before, after] {
                for (left, right) in [(100.0, 450.0), (400, 510), (1000, 1350), (0, 2000)] {
                    let start = left / zoom, end = right / zoom
                    let drawing = window.forItem(from: start, to: end, timelineWidth: 2_000)
                    #expect(drawing.x(start) == window.x(start))
                    #expect(drawing.length(start, end) == window.length(start, end))
                    #expect(max(start, drawing.lower) == max(start, window.lower))
                    #expect(min(end, drawing.upper) == min(end, window.upper))
                }
            }
        }
    }

    @Test func firstFrameMarkerIsVisible() {
        let view = TimelineViewport(left: 0, width: 920, zoom: 100)
        #expect(view.visible(0, 0))
        #expect(!view.visible(24, 24))
        #expect(!view.visible(-2, 0))
    }

    @Test @MainActor func trackTextHasContrastForLongSessions() throws {
        for track in TrackKind.allCases {
            let color = try #require(NSColor(track.color).usingColorSpace(.sRGB))
            func linear(_ c: CGFloat) -> Double { c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
            let y = 0.2126 * linear(color.redComponent) + 0.7152 * linear(color.greenComponent) + 0.0722 * linear(color.blueComponent)
            let contrast = 1.05 / (y + 0.05)
            #expect(contrast >= 5.5, "White labels on \(track) have ratio \(contrast)")
        }
    }

    @Test @MainActor func editorReadoutsStayLegibleOnWindowBackgrounds() throws {
        func luminance(_ ink: NSColor, over background: NSColor) -> Double {
            func linear(_ channel: CGFloat, _ base: CGFloat) -> Double {
                let c = base + (channel - base) * ink.alphaComponent
                return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * linear(ink.redComponent, background.redComponent)
                + 0.7152 * linear(ink.greenComponent, background.greenComponent)
                + 0.0722 * linear(ink.blueComponent, background.blueComponent)
        }
        for name: NSAppearance.Name in [.aqua, .darkAqua, .accessibilityHighContrastAqua,
                                         .accessibilityHighContrastDarkAqua] {
            let appearance = try #require(NSAppearance(named: name))
            appearance.performAsCurrentDrawingAppearance {
                guard let window = NSColor.windowBackgroundColor.usingColorSpace(.sRGB),
                      let label = NSColor(Color.editorReadout).usingColorSpace(.sRGB) else {
                    Issue.record("Missing readout colors for \(name)")
                    return
                }
                @MainActor func check(_ text: NSColor, _ background: NSColor, _ element: String) {
                    guard let color = text.usingColorSpace(.sRGB), let fill = background.usingColorSpace(.sRGB) else {
                        Issue.record("Missing \(element) colors for \(name)")
                        return
                    }
                    let ink = luminance(color, over: fill)
                    let base = luminance(fill, over: fill)
                    let contrast = (max(ink, base) + 0.05) / (min(ink, base) + 0.05)
                    #expect(contrast >= 4.5, "\(element) in \(name) has ratio \(contrast)")
                }
                check(label, window, "Editor readout")
                check(.white, NSColor(Color.captionBadge), "Caption badge")
                check(.black, NSColor(Color.captionFill), "Caption text")
                for track in TrackKind.allCases {
                    check(.white, NSColor(track.color), track.title)
                }
            }
        }
    }

    /// Opt in to measure AppKit layout work on the local Mac. Synthetic cuts have no decoder load.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["CS_LAYOUT_PROBE"] == "1"))
    @MainActor func editingWhileFitted() async throws {
        // CS_LAYOUT_COUNTS=1000,5000 measures other sizes without the slow-host cutoff.
        let custom = ProcessInfo.processInfo.environment["CS_LAYOUT_COUNTS"]?.split(separator: ",").compactMap { Int($0) }
        for n in custom ?? [30, 180, 500, 1000] {
            try Task.checkCancellation()
            let fixture = try Fixture()
            defer { fixture.cleanUp() }
            let store = EditorStore(root: fixture.root, previewEnabled: false)
            let project = Fixture.project(count: n)
            store.makeProject(project)
            let start = ProcessInfo.processInfo.systemUptime
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1040, height: 620),
                                  styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.alphaValue = 0
            window.ignoresMouseEvents = true
            defer { window.close() }
            let hosting = NSHostingView(rootView: ClipShadowsRootView().environmentObject(store))
            window.contentView = hosting
            window.orderFrontRegardless()
            hosting.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(300))
            let now = ProcessInfo.processInfo.systemUptime
            print("Layout ready", n)
            var times = [Double]()
            let seeks = Int(ProcessInfo.processInfo.environment["CS_LAYOUT_SEEKS"] ?? "") ?? 12
            for i in 1...max(12, seeks) {
                let t = ProcessInfo.processInfo.systemUptime
                store.seek(to: Double(i % 12 == 0 ? 24 : (i % 12) * 2))
                hosting.layoutSubtreeIfNeeded()
                times.append(1000 * (ProcessInfo.processInfo.systemUptime - t))
                try await Task.sleep(for: .milliseconds(20))
            }
            let end = ProcessInfo.processInfo.systemUptime
            print("Load", n, "initial including 300ms", now-start, "\(times.count) seeks elapsed", end-now, "times median", times.sorted()[times.count / 2], "max", times.max() ?? 0)
            print("Seek p95", n, times.sorted()[Int(Double(times.count - 1) * 0.95)],
                  "over 16.7 ms", times.filter { $0 > 16.7 }.count,
                  "over 33.3 ms", times.filter { $0 > 33.3 }.count)
            let lastSeek = max(12, seeks)
            #expect(store.playhead == Double((lastSeek - 1) % 12 + 1) * 2)
            #expect(store.project.clips.count == n)
            try #require(custom != nil || end - start <= 12, "Stopped before increasing the clip count on a slow host")
        }
    }
}
