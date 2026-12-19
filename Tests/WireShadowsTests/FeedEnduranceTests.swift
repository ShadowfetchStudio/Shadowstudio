import Foundation
import StudioTestSupport
import Testing
@testable import WireShadows

/// Ten synthetic feeds, two identical refreshes, then a fully offline reopen.
@Test(.enabled(if: ProcessInfo.processInfo.environment["STUDIO_FEED_STRESS"] == "1"))
func largeFeedRefreshAndOfflineReopen() throws {
    let root = StudioTestSpace.root.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
    defer { try? FileManager.default.removeItem(at: root) }
    let url = root.appending(path: "seen.sqlite")
    let start = ContinuousClock.now
    func source(_ feed: Int) -> String { "https://example.invalid/feed/\(feed)" }
    do {
        let db = FreshnessStore(path: url)
        for feed in 0..<10 {
            let items = (0..<1_000).map { index in
                "<item><title>Story \(index)</title><link>\(source(feed))/\(index)</link></item>"
            }
            let body = Data("<rss version=\"2.0\"><channel>\(items.joined())</channel></rss>".utf8)
            let entries = try RSSParser.parseChecked(data: body)
            try #require(entries.count == 1_000)
            let batch = entries.map { ($0.link, $0.link, $0.title, "local") }
            try #require(db.markBatch(batch))
            try #require(db.markBatch(batch))
            db.saveFeedCache(source(feed), etag: "fixture", lastModified: nil, body: body, observedAt: Date())
        }
    }
    let reopened = ContinuousClock.now
    let offline = FreshnessStore(path: url)
    var keys = Set<String>()
    for feed in 0..<10 {
        let body = try #require(offline.feedDocument(source(feed))?.data)
        let entries = try RSSParser.parseChecked(data: body)
        try #require(entries.count == 1_000)
        for story in entries {
            keys.insert(story.link)
            try #require(offline.hasSeen(story.link))
        }
        #expect(!offline.hasSeen(source(feed) + "/1000"))
    }
    #expect(keys.count == 10_000)
    #expect(throws: (any Error).self) {
        try RSSParser.parseChecked(data: Data("<rss><channel><item>".utf8))
    }
    let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
    print("Wire 10,000 stories. Refresh", start.duration(to: reopened),
          "offline", reopened.duration(to: .now), "main database bytes", size)
}
