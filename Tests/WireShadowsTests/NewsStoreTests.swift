import StudioTestSupport
import Foundation
import Testing
@testable import WireShadows

struct NewsStoreTests {
    @MainActor @Test func wireAppearanceKeepsExistingPreferences() {
        let defaults = StudioTestSpace.makeDefaults()
        defaults.set("dark", forKey: "appearance")
        let settings = SettingsStore(defaults: defaults)
        #expect(settings.appearance == .dark)
        settings.appearance = .light
        settings.save()
        #expect(defaults.string(forKey: "wireAppearance") == "light")
        #expect(SettingsStore(defaults: defaults).appearance == .light)
        defaults.set("corrupt", forKey: "wireAppearance")
        #expect(SettingsStore(defaults: defaults).appearance == .system)
    }

    private func withStore(_ check: (URL) throws -> Void) throws {
        let dir = StudioTestSpace.root.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: dir) }
        try check(dir.appending(path: "seen.sqlite"))
    }

    @Test func seenPersistsAcrossReopen() throws {
        try withStore { url in
            let db = FreshnessStore(path: url)
            #expect(!db.hasSeen("first"))
            #expect(db.markBatch([("first","https://example.org/story","Local story","arts")]))
            let other = FreshnessStore(path: url)
            #expect(other.hasSeen("first"))
            #expect(!other.hasSeen("second"))
        }
    }

    @Test func cacheKeepsDistinctFeedBodies() throws {
        try withStore { url in
            let db = FreshnessStore(path: url)
            let feed = "https://example.org/feed"
            let body = Data("<rss/>".utf8)
            db.saveFeedCache(feed, etag: "etag", lastModified: nil, body: body, observedAt: Date())
            #expect(db.feedDocument(feed)?.data == body)
            #expect(db.feedCache(feed).etag == "etag")
            #expect(db.feedDocument(feed + "2") == nil)
        }
    }

    @Test func staleOrFutureDatedItemsStayOut() throws {
        try withStore { url in
            let db = FreshnessStore(path: url)
            #expect(db.isWithinLookback(Date(), hours: 1))
            #expect(!db.isWithinLookback(Date().addingTimeInterval(-7200), hours: 1))
            #expect(!db.isWithinLookback(Date().addingTimeInterval(600), hours: 1))
        }
    }
}
