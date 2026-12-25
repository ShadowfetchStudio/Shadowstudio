import Foundation
import Testing
@testable import ClipShadows

@Suite("Crucible R31", .hangGuard)
struct CrucibleR31Tests {
    /// SS31-01: Swapping overlapping clips on the same track must never produce a negative
    /// `timelineStart` or move the earlier clip backward before its original start.
    @Test func swapPositionsNeverProducesNegativeOrBackwardStartForOverlappingClips() {
        var project = ClipProject(name: "OverlapSwap")
        let mediaID = UUID()
        let left = TimelineClip(id: UUID(), mediaId: mediaID, name: "Left", track: .videoMain,
                                timelineStart: 0.0, sourceStart: 0.0, sourceEnd: 10.0)
        let right = TimelineClip(id: UUID(), mediaId: mediaID, name: "Right", track: .videoMain,
                                 timelineStart: 2.0, sourceStart: 0.0, sourceEnd: 3.0)
        project.clips = [left, right]

        project.swapPositions(left, right)

        let movedLeft = project.clips.first { $0.id == left.id }!
        let movedRight = project.clips.first { $0.id == right.id }!
        #expect(movedLeft.timelineStart >= 0.0)
        #expect(movedLeft.timelineStart >= left.timelineStart)
        #expect(movedRight.timelineStart == 0.0)
    }

    /// SS31-01: Swapping non-overlapping adjacent clips preserves their combined span and gap.
    @Test func swapPositionsPreservesCombinedSpanForNonOverlappingClips() {
        var project = ClipProject(name: "AdjacentSwap")
        let mediaID = UUID()
        let left = TimelineClip(id: UUID(), mediaId: mediaID, name: "Left", track: .videoMain,
                                timelineStart: 1.0, sourceStart: 0.0, sourceEnd: 4.0) // [1, 5]
        let right = TimelineClip(id: UUID(), mediaId: mediaID, name: "Right", track: .videoMain,
                                 timelineStart: 7.0, sourceStart: 0.0, sourceEnd: 2.0) // [7, 9]
        project.clips = [left, right]

        project.swapPositions(left, right)

        let movedLeft = project.clips.first { $0.id == left.id }!
        let movedRight = project.clips.first { $0.id == right.id }!
        #expect(movedRight.timelineStart == 1.0)
        #expect(movedLeft.timelineStart == 5.0)
        #expect(movedLeft.timelineEnd == 9.0)
    }
}
