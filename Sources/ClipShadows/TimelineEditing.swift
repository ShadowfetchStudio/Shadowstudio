import Foundation

enum TrimEdge { case start, end }

/// Legal start times for one clip on its own lane. Build once per drag.
/// Even with overlapping source edits the gaps are disjoint and ordered.
struct TimelinePlacement {
    private let starts: [ClosedRange<Double>]
    private let latest: Double
    private let end: Double

    init(_ clip: TimelineClip, in clips: [TimelineClip]) {
        let duration = clip.timelineDuration
        latest = ClipProject.maximumDuration - duration
        let spans = clips.lazy.filter { $0.track == clip.track && $0.id != clip.id }
            .map { ($0.timelineStart, $0.timelineEnd) }
            .sorted { $0.0 < $1.0 }
        var gaps = [ClosedRange<Double>]()
        var cursor = 0.0
        for (start, finish) in spans {
            if cursor + duration <= start + 0.000001 {
                gaps.append(cursor...max(cursor, start - duration))
            }
            cursor = max(cursor, finish)
        }
        if cursor <= latest { gaps.append(cursor...latest) }
        starts = gaps
        end = cursor
    }

    func nearest(to requested: Double) -> Double {
        // If the new clip cannot fit, the editor rejects the overlong draft.
        guard !starts.isEmpty else { return end }
        let time = min(latest, max(0, requested))
        var lo = 0, hi = starts.count
        while lo < hi {
            let mid = lo + (hi - lo) / 2
            if starts[mid].upperBound < time { lo = mid + 1 } else { hi = mid }
        }
        guard lo < starts.count else { return starts[lo - 1].upperBound }
        let next = max(time, starts[lo].lowerBound)
        guard lo > 0 else { return next }
        let previous = starts[lo - 1].upperBound
        // An equal distance keeps the earlier gap, as in document playback.
        return time - previous <= next - time ? previous : next
    }
}

extension ClipProject {
    var frameDuration: Double { 1 / Double(fps.rawValue) }

    func frame(_ time: Double) -> Double {
        guard time.isFinite else { return 0 }
        return max(0, (time * Double(fps.rawValue)).rounded() / Double(fps.rawValue))
    }

    func snap(_ time: Double, threshold: Double, excluding id: UUID? = nil, playhead: Double? = nil) -> Double {
        // The ruler and trim handles ask on every pointer movement.
        // Keep only the nearest edge. Strict comparisons preserve the old
        // tie order of zero, marker, playhead, clip and finally caption.
        var nearest = 0.0
        var distance = abs(time)
        func consider(_ candidate: Double) {
            let delta = abs(candidate - time)
            if delta < distance {
                distance = delta
                nearest = candidate
            }
        }
        for marker in markers { consider(marker.time) }
        if let playhead { consider(playhead) }
        for clip in clips where clip.id != id {
            consider(clip.timelineStart)
            consider(clip.timelineEnd)
        }
        for cue in captions where cue.id != id {
            consider(cue.startTime)
            consider(cue.endTime)
        }
        return distance <= threshold ? nearest : frame(time)
    }

    func marker(at time: Double) -> TimelineMarker? {
        markers.first { abs($0.time - time) < frameDuration * 0.5 }
    }

    mutating func addMarker(at time: Double, name: String? = nil) {
        let t = min(totalDuration, frame(time))
        guard marker(at: t) == nil else { return }
        let title = name ?? nextMarkerName()
        markers.append(TimelineMarker(time: t, name: title))
        markers.sort { $0.time < $1.time }
    }

    private func nextMarkerName() -> String {
        var n = markers.count + 1
        let used = Set(markers.map(\.name))
        while used.contains("Marker \(n)") { n += 1 }
        return "Marker \(n)"
    }

    func markerTime(from time: Double, forward: Bool) -> Double? {
        let margin = frameDuration * 0.5
        return forward ? markers.map(\.time).filter { $0 > time + margin }.min()
                       : markers.map(\.time).filter { $0 < time - margin }.max()
    }

    func clipIndex(_ id: UUID) -> Int? { clips.firstIndex { $0.id == id } }

    func splitTarget(at time: Double, selected: UUID?) -> TimelineClip? {
        let t = frame(time)
        return preferred(clips.filter { t > $0.timelineStart + 0.0001 && t < $0.timelineEnd - 0.0001 }, selected: selected)
    }

    /// The clip a playhead command acts on. Unlike Split it includes a clip's first frame, so at
    /// a cut the incoming clip is under the playhead, and the outgoing clip's end is excluded.
    func clipUnderPlayhead(at time: Double, selected: UUID?) -> TimelineClip? {
        guard time.isFinite else { return nil }
        return preferred(clips.filter { time >= $0.timelineStart - 0.0001 && time < $0.timelineEnd - 0.0001 },
                         selected: selected)
    }

    /// Prefer the selected clip, then the main video track, as Final Cut Pro prefers the
    /// primary storyline unless a connected clip is selected.
    private func preferred(_ candidates: [TimelineClip], selected: UUID?) -> TimelineClip? {
        candidates.first { $0.id == selected } ?? candidates.first { $0.track == .videoMain } ?? candidates.first
    }

    @discardableResult
    mutating func split(_ id: UUID, at time: Double) -> UUID? {
        guard let i = clipIndex(id) else { return nil }
        let t = frame(time)
        let original = clips[i]
        var right = original
        guard t > right.timelineStart + 0.0001, t < right.timelineEnd - 0.0001 else { return nil }
        let source = right.sourceStart + (t - right.timelineStart) * right.speed
        if original.endTransform != nil {
            let middle = original.transform(at: t)
            clips[i].endTransform = middle
            right.transform = middle
        }
        clips[i].sourceEnd = source
        clips[i].fadeOut = 0
        right.id = UUID()
        right.sourceStart = source
        right.timelineStart = t
        right.transitionIn = .cut
        right.fadeIn = 0
        clips.insert(right, at: i + 1)
        remapCaptions(from: original, to: [clips[i], right])
        return right.id
    }

    /// An inspector retime moves subsequent edits by the duration delta, preserving intentional gaps.
    mutating func updateClip(_ newValue: TimelineClip) {
        guard let i = clipIndex(newValue.id), newValue.speed.isFinite else { return }
        let old = clips[i]
        var clip = newValue
        clip.speed = min(4, max(0.25, clip.speed))
        let delta = clip.timelineDuration - old.timelineDuration
        guard clip.timelineEnd <= Self.maximumDuration else { return }
        if delta > 0, clips.contains(where: {
            $0.track == old.track && $0.timelineStart > old.timelineStart && $0.timelineEnd + delta > Self.maximumDuration
        }) { return }
        // Split stills can have a nonzero source offset. Only their span matters.
        if clip.sourceEnd > Self.maximumDuration * 4,
           mediaPool.contains(where: { $0.id == clip.mediaId && $0.kind == .image }) {
            clip.sourceEnd = clip.sourceDuration
            clip.sourceStart = 0
        }
        clips[i] = clip
        if old.speed != clip.speed { remapCaptions(from: old, to: [clip]) }
        shiftFollowing(old, by: delta)
    }

    mutating func shiftFollowing(_ old: TimelineClip, by delta: Double) {
        guard abs(delta) > 0.0000001 else { return }
        var moved = Set<UUID>()
        for i in clips.indices where clips[i].track == old.track && clips[i].timelineStart > old.timelineStart {
            clips[i].timelineStart = max(0, clips[i].timelineStart + delta)
            moved.insert(clips[i].id)
        }
        var dropped = false
        for i in captions.indices {
            guard let id = captions[i].linkedClipID, moved.contains(id) else { continue }
            let start = max(0, captions[i].startTime + delta)
            let end = min(Self.maximumDuration, captions[i].endTime + delta)
            captions[i].startTime = start
            captions[i].endTime = end
            if end <= start + 0.00001 { dropped = true }
        }
        if dropped {
            captions.removeAll { $0.endTime <= $0.startTime + 0.00001 }
        }
        captions.sort { $0.startTime < $1.startTime }
    }

    mutating func removeClip(_ id: UUID, ripple: Bool) {
        guard let i = clipIndex(id) else { return }
        let removed = clips.remove(at: i)
        captions.removeAll { $0.linkedClipID == id }
        if ripple { shiftFollowing(removed, by: -removed.timelineDuration) }
    }

    /// Only resize within unused source handles and the adjacent free interval.
    mutating func trim(_ id: UUID, edge: TrimEdge, to time: Double) {
        guard let i = clipIndex(id), let asset = mediaPool.first(where: { $0.id == clips[i].mediaId }) else { return }
        let clip = trimmed(clips[i], asset: asset, edge: edge, to: time)
        remapCaptions(from: clips[i], to: [clip])
        clips[i] = clip
    }

    /// Match the committed cut without copying the project or rewriting
    /// linked captions while the pointer is still moving.
    func trimmed(_ original: TimelineClip, asset: MediaAsset, edge: TrimEdge, to time: Double) -> TimelineClip {
        var clip = original
        let others = clips.lazy.filter { $0.id != original.id && $0.track == original.track }
        let minimum = min(frameDuration, clip.timelineDuration)
        switch edge {
        case .start:
            let previousEnd = others.filter { $0.timelineStart < original.timelineStart }.map(\.timelineEnd).max() ?? 0
            let lower = asset.kind == .image ? previousEnd : max(previousEnd, clip.timelineStart - clip.sourceStart / clip.speed)
            let newTime = min(clip.timelineEnd - minimum, max(lower, frame(time)))
            if asset.kind == .image {
                let duration = clip.timelineEnd - newTime
                clip.sourceStart = 0
                clip.sourceEnd = duration * clip.speed
            } else {
                clip.sourceStart = max(0, clip.sourceStart + (newTime - clip.timelineStart) * clip.speed)
            }
            clip.timelineStart = max(0, newTime)
        case .end:
            let nextStart = others.filter { $0.timelineStart > original.timelineStart }.map(\.timelineStart).min() ?? .infinity
            let sourceLimit = asset.kind == .image ? Self.maximumDuration : clip.timelineStart + (asset.duration - clip.sourceStart) / clip.speed
            let upper = min(nextStart, sourceLimit, Self.maximumDuration)
            let newTime = max(clip.timelineStart + minimum, min(upper, frame(time)))
            let newEnd = clip.sourceStart + (newTime - clip.timelineStart) * clip.speed
            clip.sourceEnd = asset.kind == .image ? newEnd : min(asset.duration, newEnd)
        }
        if asset.kind == .image, clip.sourceEnd > Self.maximumDuration * 4 {
            clip.sourceEnd = clip.sourceDuration
            clip.sourceStart = 0
        }
        return clip
    }

    /// Return the nearest free placement without displacing any existing edit.
    func freeStart(for clip: TimelineClip, near requested: Double) -> Double {
        TimelinePlacement(clip, in: clips).nearest(to: requested)
    }

    mutating func move(_ id: UUID, to time: Double) {
        guard let i = clipIndex(id) else { return }
        let original = clips[i]
        clips[i].timelineStart = freeStart(for: original, near: frame(time))
        remapCaptions(from: original, to: [clips[i]])
    }

    mutating func closeGaps(on track: TrackKind) {
        var cursor = 0.0
        for i in clips.indices.filter({ clips[$0].track == track }).sorted(by: { clips[$0].timelineStart < clips[$1].timelineStart }) {
            let original = clips[i]
            clips[i].timelineStart = cursor
            remapCaptions(from: original, to: [clips[i]])
            cursor = clips[i].timelineEnd
        }
    }
}
