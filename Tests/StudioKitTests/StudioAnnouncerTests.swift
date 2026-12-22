import StudioKit
import Testing

@MainActor @Test func announcerPostsEachResultOnceAndSkipsEmptyText() {
    var heard: [String] = []
    let announcer = StudioAnnouncer { heard.append($0) }
    announcer.announce("Export finished.")
    announcer.announce(" \n")
    announcer.announce("Export failed. ")
    #expect(heard == ["Export finished.", "Export failed."])
}
