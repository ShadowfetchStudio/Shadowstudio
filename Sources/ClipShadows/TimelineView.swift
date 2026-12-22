import SwiftUI

struct MultiTrackTimelineView: View {
    @EnvironmentObject private var store: EditorStore
    @State private var scroll = TimelineScroll()
    @State private var position = ScrollPosition(x: 0)
    @State private var pinchBase: Double?
    private let header: CGFloat = 116

    var body: some View {
        VStack(spacing: 0) {
            TimelineTools()
            Divider()
            GeometryReader { geo in
                let available = max(1, geo.size.width - header)
                let duration = store.timelineDuration
                let zoom = store.timelineZoom
                let width = max(available, duration * zoom + 24)
                let unit = max(1, (geo.size.height - 26) / 5.45)
                let viewport = scroll.window(available: available, contentWidth: width, zoom: zoom)
                HStack(spacing: 0) {
                    labels(unit: unit)
                        .frame(width: header)
                        .overlay(alignment: .trailing) { Divider() }
                    ScrollView(.horizontal) {
                        // The scroll surface has a known size. A new set of
                        // visible clips must not change its proposed width.
                        Color.clear.overlay(alignment: .topLeading) {
                            VStack(spacing: 0) {
                                TimelineRuler(viewport: viewport)
                                    .frame(width: width, height: 26)
                                TimelineLanes(store: store, state: TimelineLaneState(store),
                                              viewport: viewport, unit: unit, width: width)
                                    .equatable()
                                    .id(store.project.id)
                            }
                        }
                        // Each overlay needs its own leading anchor. Sibling
                        // views in one overlay center the needle on the lanes.
                        .overlay(alignment: .topLeading) {
                            TimelinePlayhead(scroll: scroll, zoom: zoom, available: available, width: width,
                                             height: geo.size.height, position: $position)
                        }
                        .frame(width: width, height: geo.size.height, alignment: .topLeading)
                        .coordinateSpace(name: "timeline")
                    }
                    .scrollIndicators(.hidden)
                    .scrollPosition($position)
                    .simultaneousGesture(MagnifyGesture()
                        .onChanged { value in
                            let base = pinchBase ?? zoom
                            pinchBase = base
                            store.setZoom(base * value.magnification)
                        }
                        .onEnded { _ in pinchBase = nil })
                    .onScrollGeometryChange(for: CGFloat.self) { max(0, $0.contentOffset.x) } action: { _, x in
                        scroll.update(x)
                    }
                }
                .onChange(of: available) { _, width in store.updateFit(width: width, duration: duration) }
                .onChange(of: store.project.id, initial: true) { _, _ in
                    store.updateFit(width: available, duration: duration)
                    let target = store.playhead * store.timelineZoom - available * 0.44
                    scroll.move(to: max(0, target), position: &position)
                }
                .onChange(of: duration) { prior, value in
                    store.updateFit(width: available, duration: value, reset: prior == 0)
                }
                .onChange(of: zoom) { _, newZoom in
                    let target = store.playhead * newZoom - available * 0.44
                    scroll.move(to: max(0, min(width - available, target)), position: &position)
                }
            }
            Divider()
            TimelineStatus()
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private func labels(unit: CGFloat) -> some View {
        VStack(spacing: 0) {
            Button {
                store.showLibrary = true
                store.showPage(.edit)
                store.showIndex = true
            } label: {
                Label("Index", systemImage: "list.bullet").font(.caption.weight(.medium))
                    .frame(maxWidth: .infinity, minHeight: 26, alignment: .leading)
                    .padding(.leading, 12).contentShape(Rectangle())
            }.buttonStyle(.plain).help("Open the timeline index")
            laneTitle("Captions", code: "T1", color: .captionBadge, height: unit * 0.78)
            ForEach(TimelineLanes.order, id: \.self) { lane in
                laneTitle(lane.title, code: lane.code, color: lane.color, height: TimelineLanes.laneHeight(lane, unit: unit))
            }
        }
    }

    private func laneTitle(_ title: String, code: String, color: Color, height: CGFloat) -> some View {
        HStack(spacing: 7) {
            TrackBadge(code: code, color: color)
            Text(title).font(.callout.weight(.medium)).lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.leading, 10)
        .frame(height: height)
        .overlay(alignment: .top) { Divider() }
    }
}

/// Moving the needle inside the viewport requires neither a new ruler nor
/// a layout of the lanes. Scroll only when playback leaves the visible area.
private struct TimelinePlayhead: View {
    @EnvironmentObject private var store: EditorStore
    let scroll: TimelineScroll
    let zoom: Double
    let available: CGFloat
    let width: CGFloat
    let height: CGFloat
    @Binding var position: ScrollPosition

    var body: some View {
        VStack(spacing: 0) {
            Image(systemName: "arrowtriangle.down.fill").font(.body.bold())
            Rectangle().frame(width: 2)
        }.frame(width: 10, height: height)
            .foregroundStyle(Color(red: 1, green: 0.39, blue: 0.34))
            .shadow(color: .black.opacity(0.7), radius: 1)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .offset(x: store.playhead * zoom - 5)
            .onChange(of: store.playheadRevision) { _, _ in
                let x = store.playhead * zoom
                if !scroll.containsPlayhead(x, available: available) {
                    let target = x - available * (store.isPlaying ? 0.12 : 0.5)
                    scroll.move(to: max(0, min(width - available, target)), position: &position)
                }
            }
    }
}

/// AppKit scrolls the existing content continuously. Keep the precise origin
/// for follow-playhead decisions, but invalidate the lanes only at intervals.
@MainActor @Observable
final class TimelineScroll {
    @ObservationIgnored private(set) var left = 0.0
    @ObservationIgnored private var requested = 0.0
    private var start = 0.0
    private static let step = 180.0
    private static let margin = 30.0

    func containsPlayhead(_ x: Double, available: Double) -> Bool {
        x >= left && x <= left + available - 2
    }

    // SwiftUI can deliver the next seek before reporting a zoom's new
    // geometry. Use the requested origin for that decision immediately.
    // Leave the drawing window alone until the scroll view actually moves.
    func move(to x: Double, position: inout ScrollPosition) {
        left = x
        // At the app's design version (SDK 15), SwiftUI ignores a request equal to the last one,
        // even after a resize has moved the view. Differ by the smallest step so it always scrolls.
        requested = x == requested ? x.nextUp : x
        position.scrollTo(x: requested)
    }

    func update(_ x: Double) {
        left = max(0, x)
        let next = (left / Self.step).rounded(.down) * Self.step
        if start != next { start = next }
    }

    func window(available: Double, contentWidth: Double, zoom: Double) -> TimelineViewport {
        // Reserve the same 240 extra points as before, including enough
        // space on either side to draw partial clips during a scroll.
        let lower = max(0, min(start - Self.margin, contentWidth - available))
        let upper = min(contentWidth, start + available + Self.step + Self.margin)
        return TimelineViewport(left: lower, width: upper - lower, zoom: zoom)
    }
}

struct TimelineViewport: Equatable {
    let left: Double
    let width: Double
    let zoom: Double
    var lower: Double { left / zoom }
    var upper: Double { (left + width) / zoom }

    func visible(_ start: Double, _ end: Double) -> Bool { start < upper && (end > lower || (start == end && start == lower)) }
    func x(_ start: Double) -> Double { max(lower, start) * zoom }
    func length(_ start: Double, _ end: Double) -> Double { max(2, (min(end, upper) - max(start, lower)) * zoom) }

    static let labelWidth = 16.0
    static let handleWidth = 42.0

    /// Keep independent stacking and drag handles whenever intervals
    /// overlap, are out of order, or are wide enough to trim directly.
    func canGroup<Item>(_ items: [Item], start: KeyPath<Item, Double>, end: KeyPath<Item, Double>) -> Bool {
        var right = -Double.infinity
        for item in items {
            let x = item[keyPath: start] * zoom
            let width = max(2, (item[keyPath: end] - item[keyPath: start]) * zoom)
            guard x >= right, width <= Self.handleWidth else { return false }
            right = x + width
        }
        return !items.isEmpty
    }

    /// Keep the coordinate space of a fully visible item stable across a pan.
    /// Only the items intersecting the edges need the cropped drawing bounds.
    func forItem(from start: Double, to end: Double, timelineWidth: Double) -> Self {
        if start < lower || end > upper { return self }
        return Self(left: 0, width: timelineWidth, zoom: zoom)
    }

    var step: Double {
        let base = 64 / zoom
        let unit = pow(10.0, floor(log10(base)))
        return ([1.0, 2, 5, 10].first { $0 * unit >= base } ?? 10) * unit
    }
}

private struct TimelineRuler: View {
    @EnvironmentObject private var store: EditorStore
    let viewport: TimelineViewport

    var body: some View {
        ZStack(alignment: .leading) {
            Rectangle().fill(Color(nsColor: .controlBackgroundColor).opacity(0.48))
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("timeline")).onChanged { value in
                    if store.isPlaying { store.pause() }
                    let time = value.location.x / viewport.zoom
                    store.seek(to: store.snapping ? store.project.snap(time, threshold: 5 / viewport.zoom) : store.project.frame(time))
                })
            Canvas { context, size in
                if let range = store.exportRange {
                    let x1 = range.lowerBound * viewport.zoom - viewport.left
                    let x2 = range.upperBound * viewport.zoom - viewport.left
                    let band = CGRect(x: x1, y: 0, width: x2 - x1, height: size.height)
                    context.fill(Path(band), with: .color(.accentColor.opacity(0.18)))
                    context.fill(Path(CGRect(x: x1, y: 0, width: x2 - x1, height: 3)), with: .color(.accentColor))
                    for edge in [x1, x2 - 2] {
                        context.fill(Path(CGRect(x: edge, y: 0, width: 2, height: size.height)), with: .color(.accentColor))
                    }
                }
                let step = viewport.step
                let start = max(0, floor(viewport.left / viewport.zoom / step) * step)
                let end = (viewport.left + viewport.width) / viewport.zoom
                for time in stride(from: start, through: end, by: step) {
                    let x = time * viewport.zoom - viewport.left
                    let label = step < 1 ? String(format: "%.1fs", time)
                        : String(format: "%02d:%02d", Int(time) / 60, Int(time) % 60)
                    if x >= -1 && x + 6 + Double(label.count) * 6.3 <= size.width {
                        context.draw(Text(label).font(.caption.monospacedDigit()).foregroundColor(.primary),
                                     at: CGPoint(x: x + 5, y: 4), anchor: .topLeading)
                    }
                    for n in 0..<5 {
                        let tick = x + Double(n) * step * viewport.zoom / 5
                        let h = n == 0 ? 8.0 : 4.0
                        context.fill(Path(CGRect(x: tick, y: size.height - h, width: 1, height: h)),
                                     with: .color(.secondary.opacity(0.5)))
                    }
                }
            }
            .frame(width: viewport.width, height: 26).offset(x: viewport.left)
            .allowsHitTesting(false)
            ForEach(store.project.markers.filter { viewport.visible($0.time, $0.time) }) { marker in
                Button { store.seek(to: marker.time) } label: {
                    Image(systemName: "bookmark.fill").foregroundStyle(Color.orange).font(.callout)
                        .shadow(color: .black.opacity(0.3), radius: 1)
                }
                .buttonStyle(.plain)
                .offset(x: max(0, marker.time * viewport.zoom - 5), y: 5)
                .help("\(marker.name) · \(store.clock(marker.time))")
                .accessibilityLabel("Marker, \(marker.name), \(store.clock(marker.time))")
                .contextMenu {
                    Button("Remove Marker", role: .destructive) {
                        store.edit("Remove Marker", preview: false) { $0.markers.removeAll { $0.id == marker.id } }
                    }
                }
            }
        }
    }
}

private struct LaneFloor: View {
    @EnvironmentObject private var store: EditorStore
    var body: some View {
        Color(nsColor: .controlBackgroundColor).opacity(0.64)
            .overlay(alignment: .top) { Divider() }
            .contentShape(Rectangle())
            .onTapGesture(coordinateSpace: .named("timeline")) { p in
                store.selectClip(nil)
                store.pause()
                store.seek(to: store.project.frame(p.x / store.timelineZoom))
            }
    }
}

/// Everything a lane displays, without the 30 Hz player clock. Equality compares
/// `projectRevision` in O(1) instead of diffing thousands of clips on every playhead tick.
struct TimelineLaneState: Equatable {
    let projectRevision: Int
    let index: TimelineClipIndex
    var clips: [TimelineClip] { index.clips }
    let captions: [CaptionCue]
    let fps: FrameRatePreset
    let clipID: UUID?
    let captionID: UUID?
    let busy: Bool

    @MainActor init(_ store: EditorStore) {
        projectRevision = store.projectRevision
        index = store.timelineClipIndex
        captions = store.project.captions
        fps = store.project.fps
        clipID = store.selectedClipId
        captionID = store.selectedCaptionId
        busy = store.busy
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.projectRevision == rhs.projectRevision && lhs.clipID == rhs.clipID
            && lhs.captionID == rhs.captionID && lhs.busy == rhs.busy
    }
}

/// Keep an item in its slot as neighbors scroll in and out during a drag. This cache
/// retains only identifiers from the last small window on each track.
@MainActor final class TimelineSlots<Item: Identifiable> where Item.ID == UUID {
    struct Cell: Identifiable {
        let id: Int
        let item: Item
    }
    // The caption track has no media kind.
    private var previous: [TrackKind?: [UUID: Int]] = [:]

    func cells(for items: [Item], on track: TrackKind? = nil) -> [Cell] {
        let prior = previous[track] ?? [:]
        let reserved = Set(items.compactMap { prior[$0.id] })
        var retained = [UUID: Int]()
        var next = 0
        let cells = items.map { item in
            let slot: Int
            if let existing = prior[item.id], retained[item.id] == nil {
                slot = existing
            } else {
                while reserved.contains(next) { next += 1 }
                slot = next
                next += 1
            }
            retained[item.id] = slot
            return Cell(id: slot, item: item)
        }
        previous[track] = retained
        return cells
    }
}

private struct TimelineLanes: View, Equatable {
    static let order: [TrackKind] = [.videoOverlay, .videoMain, .audioVoice, .audioMusic]
    /// Above this many visible items in one lane, each clip is only a few points wide.
    /// Render the lane in a single Canvas instead of thousands of SwiftUI views.
    static let denseThreshold = 120
    let store: EditorStore
    let state: TimelineLaneState
    let viewport: TimelineViewport
    let unit: CGFloat
    let width: CGFloat
    @AppStorage("timelineThumbnails") private var thumbnails = true
    @AppStorage("timelineWaveforms") private var waveforms = true
    @State private var slots = TimelineSlots<TimelineClip>()

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.store === rhs.store && lhs.state == rhs.state && lhs.viewport == rhs.viewport
            && lhs.unit == rhs.unit && lhs.width == rhs.width
    }

    var body: some View {
        VStack(spacing: 0) {
            CaptionLane(store: store, state: state, viewport: viewport, height: unit * 0.78, width: width)
                .frame(width: width, height: unit * 0.78)
            ForEach(Self.order, id: \.self) { lane in
                let height = Self.laneHeight(lane, unit: unit)
                let starts = state.index.starts[lane]
                let visible = state.index.visible(on: lane, in: viewport)
                ZStack(alignment: .leading) {
                    LaneFloor()
                    if visible.count > Self.denseThreshold {
                        DenseClipLane(store: store, lane: lane, clips: visible, viewport: viewport,
                                      height: max(12, height - 6), selectedID: state.clipID)
                    } else if viewport.canGroup(visible, start: \.timelineStart, end: \.timelineEnd) {
                        ShortTimelineLane(items: visible.map { block($0, height: height, starts: starts).shortItem },
                                   store: store, viewport: viewport, height: max(12, height - 6), fill: lane.color)
                    } else {
                        ForEach(slots.cells(for: visible, on: lane)) { cell in
                            block(cell.item, height: height, starts: starts)
                        }
                    }
                }
                .frame(width: width, height: height)
            }
        }
    }

    private func block(_ clip: TimelineClip, height: Double, starts: ClosedRange<Double>?) -> ClipBlock {
        ClipBlock(store: store, clip: clip,
                    viewport: viewport.forItem(from: clip.timelineStart, to: clip.timelineEnd, timelineWidth: width),
                    height: max(12, height - 6),
                    thumbnails: thumbnails, waveforms: waveforms, selected: state.clipID == clip.id,
                    asset: store.media(for: clip.mediaId), busy: state.busy, fps: state.fps,
                    canMoveEarlier: starts.map { clip.timelineStart > $0.lowerBound } ?? false,
                    canMoveLater: starts.map { clip.timelineStart < $0.upperBound } ?? false)
    }

    static func laneHeight(_ lane: TrackKind, unit: CGFloat) -> CGFloat {
        switch lane {
        case .videoMain: return unit * 1.55
        case .videoOverlay: return unit * 1.12
        case .audioVoice, .audioMusic: return unit
        }
    }
}

private struct ClipBlock: View {
    // Actions read the live playhead and snapping preferences at gesture time.
    let store: EditorStore
    let clip: TimelineClip
    let viewport: TimelineViewport
    let height: CGFloat
    let thumbnails: Bool
    let waveforms: Bool
    let selected: Bool
    let asset: MediaAsset?
    let busy: Bool
    let fps: FrameRatePreset
    let canMoveEarlier: Bool
    let canMoveLater: Bool
    @State private var pending: TimelineClip?
    @GestureState private var movingID: UUID?
    private var draft: TimelineClip? {
        get { pending?.id == clip.id ? pending : nil }
        nonmutating set { pending = newValue }
    }

    var body: some View {
        let current = draft ?? clip
        let width = viewport.length(current.timelineStart, current.timelineEnd)
        block(current, width: width)
            .opacity(draft == nil ? 1 : 0.86)
            .offset(x: viewport.x(current.timelineStart))
            .onChange(of: clip.id) { old, _ in
                if pending?.id == old { pending = nil }
            }
    }

    private func target(width: Double) -> TimelineTarget {
        let hint = width > TimelineViewport.handleWidth ? "Select and drag an edge to trim." : "Zoom in to trim."
        return TimelineTarget(
            label: clip.accessibilityDescription(clock: { TimecodeFormatter.format($0, fps: fps.rawValue) }),
            help: "\(clip.name) · \(clip.timelineDuration.durationText)\nDrag to move. \(hint)",
            selected: selected, menu: { NSHostingMenu(rootView: clipMenu) },
            activate: { store.focus(clip, at: clip.timelineStart) })
    }

    var shortItem: ShortTimelineItem<some View> {
        ShortTimelineItem(id: clip.id, time: clip.timelineStart, duration: clip.timelineDuration,
                          target: target(width: clip.timelineDuration * viewport.zoom), contents: .media(shortContents),
                          click: click, preview: previewMove, commit: commitMove)
    }

    private func shortContents(width: Double, time: Double) -> some View {
        var current = clip
        current.timelineStart = time
        return clipContents(current, width: width)
    }

    private func click(_ time: Double) {
        store.pause()
        store.focus(clip, at: min(clip.timelineEnd, max(clip.timelineStart, store.project.frame(time))))
    }

    private func previewMove(_ time: Double, starting: Bool) -> Double {
        if starting { store.pause(); store.focus(clip) }
        return store.previewStart(for: clip, near: snap(time))
    }

    private func commitMove(_ time: Double) {
        store.edit("Move Clip") { $0.move(clip.id, to: time) }
    }

    @ViewBuilder
    private func block(_ current: TimelineClip, width: CGFloat) -> some View {
        let target = target(width: width)
        // Very short clips only need a colored button with a selection outline.
        // Choose the drawing style from the original width throughout a drag.
        if clip.timelineDuration * viewport.zoom <= TimelineViewport.labelWidth {
            movable(target)
                .frame(width: width, height: height)
                .background(clip.track.color, in: RoundedRectangle(cornerRadius: 5))
                .overlay(SelectionOutline(selected: selected))
        } else {
            clipContents(current, width: width)
                .frame(width: width, height: height, alignment: .leading)
                .background(clip.track.color)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .overlay {
                    ZStack {
                        movable(target)
                        if selected && width > TimelineViewport.handleWidth {
                            HStack(spacing: 0) {
                                if current.timelineStart >= viewport.lower { handle(.start) }
                                Spacer(minLength: 1)
                                if current.timelineEnd <= viewport.upper { handle(.end) }
                            }.id(clip.id)
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 5))
                .overlay(SelectionOutline(selected: selected))
        }
    }

    private func movable(_ surface: some View) -> some View {
        surface
            .contentShape(Rectangle())
            .gesture(moveGesture)
            .onTapGesture(coordinateSpace: .named("timeline")) { p in
                click(p.x / viewport.zoom)
            }
    }

    @ViewBuilder
    private func clipContents(_ current: TimelineClip, width: CGFloat) -> some View {
        if width > TimelineViewport.labelWidth {
            let isVideo = clip.track.isVideo
            ZStack(alignment: .leading) {
                if waveforms, let asset, asset.hasAudio, !clip.muted {
                    Waveform(asset: asset, directory: store.mediaDir, slice: WaveformSlice(current, in: viewport))
                        .equatable()
                        .id(asset)
                        .frame(height: max(8, height - 4))
                        .opacity(isVideo ? 0.42 : 1.0)
                }
                if width <= TimelineViewport.handleWidth {
                    // A mute symbol and a name together would clip both.
                    Group {
                        if clip.muted && asset?.hasAudio == true {
                            Image(systemName: "speaker.slash.fill").font(.caption2)
                        } else {
                            Text(current.name).font(.callout.weight(.semibold)).lineLimit(1)
                        }
                    }
                    .foregroundStyle(.white).padding(.horizontal, 3).padding(.vertical, 1)
                    .background(clip.track.color, in: RoundedRectangle(cornerRadius: 3))
                    .frame(width: width)
                } else {
                    HStack(spacing: 0) {
                        if thumbnails, isVideo, let asset, width > 125, height >= 27 {
                            Thumbnail(asset: asset, directory: store.mediaDir, time: clip.sourceStart)
                                .id(clip.id)
                                .frame(width: min(width * 0.32, height * 1.65, 100), height: height)
                                .clipped()
                        }
                        HStack(spacing: 4) {
                            if clip.muted, asset?.hasAudio == true {
                                Image(systemName: "speaker.slash.fill").font(.caption2)
                            }
                            if clip.endTransform != nil, width > 190 {
                                Image(systemName: "diamond.fill").font(.caption2).imageScale(.small)
                                    .accessibilityLabel("Animated")
                            }
                            Text(current.name).font(.callout.weight(.semibold)).lineLimit(1)
                            if width > 225 && current.speed != 1 {
                                Text(current.speed.formatted(.number.precision(.fractionLength(0...2))) + "×").font(.caption.bold())
                            }
                        }
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(clip.track.color, in: RoundedRectangle(cornerRadius: 4))
                        .padding(.leading, selected ? 8 : 3)
                        Spacer(minLength: 0)
                        if width > 210 {
                            Text(current.timelineDuration.durationText).font(.caption.monospacedDigit()).fixedSize()
                                .padding(.horizontal, 5).padding(.vertical, 2)
                                .background(clip.track.color, in: RoundedRectangle(cornerRadius: 4))
                                .padding(.trailing, selected ? 10 : 3)
                        }
                    }.foregroundStyle(.white)
                }
            }
        } else {
            // An empty builder would remove the background and the hit
            // target from narrow clips even though they remain editable.
            Color.clear
        }
    }

    private var moveGesture: some Gesture {
        DragGesture(minimumDistance: 4, coordinateSpace: .named("timeline"))
            .updating($movingID) { _, id, _ in
                if id == nil { id = clip.id }
            }
            .onChanged { value in
                guard movingID == nil || movingID == clip.id else { return }
                // A jump between mouse-down and the first drag event can
                // reuse this drawing surface. Only the original cut owns it.
                let start = value.startLocation.x - viewport.x(clip.timelineStart)
                guard start >= 0, start <= viewport.length(clip.timelineStart, clip.timelineEnd) else { return }
                let time = clip.timelineStart + value.translation.width / viewport.zoom
                var copy = clip
                copy.timelineStart = previewMove(time, starting: draft == nil)
                draft = copy
            }
            .onEnded { _ in
                if let draft { commitMove(draft.timelineStart) }
                draft = nil
            }
    }

    private func snap(_ time: Double) -> Double {
        store.snapping ? store.project.snap(time, threshold: 7 / viewport.zoom, excluding: clip.id, playhead: store.playhead)
                       : store.project.frame(time)
    }

    private func handle(_ edge: TrimEdge) -> some View {
        Rectangle()
            .fill(Color.white)
            .frame(width: 9)
            .overlay(Capsule().fill(.black.opacity(0.8)).frame(width: 1.5, height: min(15, height / 2)))
            .contentShape(Rectangle())
            .help(edge == .start ? "Trim start" : "Trim end")
            .gesture(DragGesture(minimumDistance: 1, coordinateSpace: .named("timeline"))
                .onChanged { value in
                    guard let asset else { return }
                    if draft == nil { store.pause() }
                    let origin = edge == .start ? clip.timelineStart : clip.timelineEnd
                    let time = snap(origin + value.translation.width / viewport.zoom)
                    draft = store.project.trimmed(clip, asset: asset, edge: edge, to: time)
                }
                .onEnded { _ in
                    if let draft {
                        let time = edge == .start ? draft.timelineStart : draft.timelineEnd
                        store.edit("Trim Clip") { $0.trim(clip.id, edge: edge, to: time) }
                    }
                    draft = nil
                })
    }

    @ViewBuilder private var clipMenu: some View {
        Button("Show in Inspector") { store.focus(clip); store.showInspector = true }
        Button("Move Earlier") { store.focus(clip); store.reorderSelected(forward: false) }
            .disabled(!canMoveEarlier)
        Button("Move Later") { store.focus(clip); store.reorderSelected(forward: true) }
            .disabled(!canMoveLater)
        Button("Duplicate") { store.selectClip(clip.id); store.duplicateSelectedClip() }
        if let asset, asset.hasAudio {
            if clip.track.isVideo {
                Button("Detach Audio") { store.focus(clip); store.detachAudio() }.disabled(clip.muted)
            }
            Button(clip.muted ? "Unmute" : "Mute") { store.selectClip(clip.id); store.selectedClip?.muted.toggle() }
            Button("Find Silence…") { store.selectClip(clip.id); store.sheet = .silence }.disabled(busy)
            Button("Transcribe…") { store.selectClip(clip.id); store.sheet = .transcribe }.disabled(busy)
        }
        Divider()
        Button("Delete", role: .destructive) { store.selectClip(clip.id); store.deleteSelectedClip(ripple: false) }
        Button("Ripple Delete", role: .destructive) { store.selectClip(clip.id); store.deleteSelectedClip() }
    }
}

/// A move changes a clip's place in the edit, but only the visible source
/// samples and their gains affect the waveform. Keep offsets clip-relative.
struct WaveformSlice: Equatable {
    let start, end, sourceStart, speed, volume, duration, fadeIn, fadeOut: Double

    init(_ clip: TimelineClip, in viewport: TimelineViewport) {
        duration = clip.timelineDuration
        start = min(duration, max(0, viewport.lower - clip.timelineStart))
        end = min(duration, max(0, viewport.upper - clip.timelineStart))
        sourceStart = clip.sourceStart
        speed = clip.speed
        volume = clip.volume
        fadeIn = min(clip.fadeIn, duration * 0.5)
        fadeOut = min(clip.fadeOut, duration * 0.5)
    }

    func amplitude(at fraction: Double, peaks: [Float], sourceDuration: Double) -> Double {
        guard !peaks.isEmpty, end > start, sourceDuration > 0 else { return 0 }
        let local = start + (end - start) * fraction
        let source = sourceStart + local * speed
        let position = min(1, max(0, source / sourceDuration))
        let index = min(peaks.count - 1, Int(Double(peaks.count) * position))
        let gainIn = fadeIn > 0 ? min(1, local / fadeIn) : 1
        let gainOut = fadeOut > 0 ? min(1, (duration - local) / fadeOut) : 1
        return sqrt(max(0, Double(peaks[index]) * gainIn * gainOut)) * volume
    }
}

struct Waveform: View, Equatable {
    private struct Request: Equatable {
        let asset: MediaAsset
        let directory: URL
    }

    let asset: MediaAsset
    let directory: URL
    let slice: WaveformSlice
    @State private var peaks: [Float] = []

    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.slice == rhs.slice && lhs.asset == rhs.asset && lhs.directory == rhs.directory
    }

    var body: some View {
        Canvas { context, size in
            guard !peaks.isEmpty, size.width > 1, asset.duration > 0, slice.end > slice.start else { return }
            var path = Path()
            for x in stride(from: 0.0, to: size.width, by: 2.5) {
                let volume = slice.amplitude(at: x / size.width, peaks: peaks, sourceDuration: asset.duration)
                let h = max(1, size.height * min(1, volume * 2.1))
                path.addRect(CGRect(x: x, y: (size.height - h) / 2, width: 1.5, height: h))
            }
            context.fill(path, with: .color(.white.opacity(0.72)))
        }
        .task(id: Request(asset: asset, directory: directory)) {
            peaks = []
            guard let next = try? await MediaPreviews.shared.waveform(for: asset, in: directory),
                  !Task.isCancelled else { return }
            peaks = next
        }
        .accessibilityHidden(true)
    }
}

private struct DenseClipLane: View {
    let store: EditorStore
    let lane: TrackKind
    let clips: [TimelineClip]
    let viewport: TimelineViewport
    let height: CGFloat
    let selectedID: UUID?
    @Environment(\.editorDisplay) private var display

    var body: some View {
        Canvas { context, size in
            let fill = lane.color
            let border = Color.primary.opacity(display.emphasizeSelection ? 0.7 : 0.24)
            var selectedRect: CGRect?
            for clip in clips {
                let x = viewport.x(clip.timelineStart) - viewport.left
                let w = viewport.length(clip.timelineStart, clip.timelineEnd)
                guard x + w >= 0, x <= size.width else { continue }
                let rect = CGRect(x: x, y: 0, width: w, height: size.height)
                if clip.id == selectedID {
                    selectedRect = rect
                }
                context.fill(Path(rect), with: .color(fill))
                if w >= 3 {
                    context.fill(Path(CGRect(x: x, y: 0, width: 0.75, height: size.height)), with: .color(border))
                }
            }
            if let rect = selectedRect {
                SelectionOutline.drawOverview(rect, in: context, emphasized: display.emphasizeSelection)
            }
        }
        .frame(width: viewport.width, height: height)
        .offset(x: viewport.left)
        .contentShape(Rectangle())
        .onTapGesture(coordinateSpace: .named("timeline")) { p in
            let t = p.x / viewport.zoom
            store.pause()
            if let hit = clips.first(where: { t >= $0.timelineStart && t <= $0.timelineEnd }) {
                store.focus(hit, at: min(hit.timelineEnd, max(hit.timelineStart, store.project.frame(t))))
            } else {
                store.selectClip(nil)
                store.seek(to: store.project.frame(t))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(lane.title) track, \(clips.count) clips visible. Zoom in to edit individual clips.")
    }
}

private struct CaptionLane: View {
    let store: EditorStore
    let state: TimelineLaneState
    let viewport: TimelineViewport
    let height: CGFloat
    let width: CGFloat
    @State private var slots = TimelineSlots<CaptionCue>()
    @Environment(\.editorDisplay) private var display

    var body: some View {
        let visible = state.captions.filter { viewport.visible($0.startTime, $0.endTime) }
        ZStack(alignment: .leading) {
            LaneFloor()
            if visible.count > TimelineLanes.denseThreshold {
                Canvas { context, size in
                    var selectedRect: CGRect?
                    for cue in visible {
                        let x = viewport.x(cue.startTime) - viewport.left
                        let w = viewport.length(cue.startTime, cue.endTime)
                        guard x + w >= 0, x <= size.width else { continue }
                        let rect = CGRect(x: x, y: 0, width: w, height: size.height)
                        context.fill(Path(rect), with: .color(.captionFill))
                        if cue.id == state.captionID { selectedRect = rect }
                    }
                    if let rect = selectedRect {
                        SelectionOutline.drawOverview(rect, in: context, emphasized: display.emphasizeSelection)
                    }
                }
                .frame(width: viewport.width, height: max(12, height - 5))
                .offset(x: viewport.left)
                .contentShape(Rectangle())
                .onTapGesture(coordinateSpace: .named("timeline")) { p in
                    let t = p.x / viewport.zoom
                    if let hit = visible.first(where: { t >= $0.startTime && t <= $0.endTime }) {
                        store.focus(hit)
                    } else {
                        store.pause()
                        store.seek(to: store.project.frame(t))
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Captions track, \(visible.count) captions visible. Zoom in to edit individual captions.")
            } else if viewport.canGroup(visible, start: \.startTime, end: \.endTime) {
                ShortTimelineLane(items: visible.map { cue in
                    CaptionBlock(store: store, cue: cue, selected: state.captionID == cue.id,
                                 viewport: viewport, height: max(12, height - 5)).shortItem
                }, store: store, viewport: viewport, height: max(12, height - 5), fill: .captionFill)
            } else {
                ForEach(slots.cells(for: visible)) { cell in
                    CaptionBlock(store: store, cue: cell.item, selected: state.captionID == cell.item.id,
                                 viewport: viewport.forItem(from: cell.item.startTime, to: cell.item.endTime, timelineWidth: width),
                                 height: max(12, height - 5))
                        .zIndex(state.captionID == cell.item.id ? 1 : 0)
                }
            }
        }
    }
}

private struct CaptionBlock: View {
    let store: EditorStore
    let cue: CaptionCue
    let selected: Bool
    let viewport: TimelineViewport
    let height: CGFloat
    @State private var moving: (id: UUID, time: Double)?

    private var target: TimelineTarget {
        TimelineTarget(label: "Caption, \(store.clock(cue.startTime)), \(cue.duration.durationText), \(cue.text)",
                        help: cue.text, selected: selected,
                        menu: {
                            NSHostingMenu(rootView: Button("Delete Caption", role: .destructive) {
                                store.deleteCaption(cue)
                            })
                        },
                        activate: { store.focus(cue) })
    }

    var shortItem: ShortTimelineItem<EmptyView> {
        ShortTimelineItem(id: cue.id, time: cue.startTime, duration: cue.duration, target: target,
                          contents: .caption(cue.text), click: { _ in store.focus(cue) },
                          preview: { time, _ in previewMove(time) }, commit: commitMove)
    }

    private var label: some View {
        Text(cue.text).lineLimit(1).font(.callout.weight(.medium))
            .foregroundStyle(.black).padding(.horizontal, 6)
            .frame(maxHeight: height).clipped()
    }

    private func previewMove(_ time: Double) -> Double {
        let snap = store.snapping ? store.project.snap(time, threshold: 7 / viewport.zoom,
                                                       excluding: cue.id, playhead: store.playhead)
                                  : store.project.frame(time)
        return max(0, snap)
    }

    private func commitMove(_ time: Double) {
        var copy = cue
        copy.startTime = time
        copy.endTime = time + cue.duration
        copy.linkedClipID = nil
        store.selectCaption(cue.id)
        store.selectedCaption = copy
    }

    var body: some View {
        let start = moving.flatMap { $0.id == cue.id ? $0.time : nil } ?? cue.startTime
        let width = viewport.length(start, start + cue.duration)
        RoundedRectangle(cornerRadius: 5)
            .fill(Color.captionFill)
            .frame(width: width, height: height)
            .overlay(alignment: .leading) {
                if width > TimelineViewport.labelWidth {
                    label
                }
            }
            .overlay(SelectionOutline(selected: selected))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .overlay {
                target
                    .contentShape(Rectangle())
                    .onTapGesture { store.focus(cue) }
                    .gesture(drag)
            }
            .offset(x: viewport.x(start))
            .onChange(of: cue.id) { old, _ in
                if moving?.id == old { moving = nil }
            }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 4, coordinateSpace: .named("timeline"))
            .onChanged { value in
                // A distant seek can reuse the surface before the first drag event.
                let x = value.startLocation.x - viewport.x(cue.startTime)
                guard moving == nil || moving?.id == cue.id,
                      x >= 0, x <= viewport.length(cue.startTime, cue.endTime) else { return }
                let time = cue.startTime + value.translation.width / viewport.zoom
                moving = (cue.id, previewMove(time))
            }
            .onEnded { _ in
                defer { moving = nil }
                guard let moving, moving.id == cue.id else { return }
                commitMove(moving.time)
            }
    }
}

extension TimelineClip {
    /// What VoiceOver reads for a clip: lane, name, start, length, and any state that is otherwise shown only by color or symbol.
    func accessibilityDescription(clock: (Double) -> String) -> String {
        var parts = [track.title, name, clock(timelineStart), timelineDuration.durationText]
        if speed != 1 { parts.append("\(speed.formatted(.number.precision(.fractionLength(0...2))))× speed") }
        if muted { parts.append("muted") }
        if endTransform != nil { parts.append("animated") }
        return parts.joined(separator: ", ")
    }
}
