import Foundation

/// A project may contain overlapping clips and tracks in any order. Store
/// the time span of each page in document order so a viewport can skip
/// whole pages without resorting clips or changing which clip wins a hit.
struct TimelineClipIndex {
    private struct Page {
        let range: Range<Int>
        let first: Double
        let last: Double
    }

    let clips: [TimelineClip]
    let starts: [TrackKind: ClosedRange<Double>]
    private let pages: [Page]

    init(_ clips: [TimelineClip]) {
        self.clips = clips
        starts = ClipProject.startBounds(of: clips)
        let size = 64
        pages = stride(from: 0, to: clips.count, by: size).map { offset in
            let range = offset..<min(offset + size, clips.count)
            var first = Double.infinity
            var last = -Double.infinity
            for clip in clips[range] {
                first = min(first, clip.timelineStart)
                last = max(last, clip.timelineEnd)
            }
            return Page(range: range, first: first, last: last)
        }
    }

    func visible(on track: TrackKind, in viewport: TimelineViewport) -> [TimelineClip] {
        guard starts[track] != nil else { return [] }
        let lower = viewport.lower, upper = viewport.upper
        if starts.count == 1 && pages.allSatisfy({ $0.first >= lower && $0.last < upper }) {
            return clips
        }
        var result = [TimelineClip]()
        for page in pages where page.first < upper && page.last >= lower {
            for clip in clips[page.range] where clip.track == track && viewport.visible(clip.timelineStart, clip.timelineEnd) {
                result.append(clip)
            }
        }
        return result
    }
}
