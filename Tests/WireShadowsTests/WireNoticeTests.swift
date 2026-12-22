import Foundation
import StudioTestSupport
import Testing
import UserNotifications
@testable import WireShadows

/// Uses a fake Notification Center. No permission prompt or real notice.
@MainActor
struct WireNoticeTests {
    private final class FakeCenter: NoticeCenter {
        var grant = true
        var asked = 0
        var posted: [UNNotificationRequest] = []
        var removed: [String] = []
        func requestPermission() async throws -> Bool { asked += 1; return grant }
        func hasPermission() async -> Bool { asked > 0 && grant }
        func add(_ request: UNNotificationRequest) async throws { posted.append(request) }
        func remove(_ identifier: String) { removed.append(identifier) }
    }

    /// The identity in the Info.plist that scripts/build.sh ships.
    private func shipped() throws -> String {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appending(path: "../../Info.plist").standardizedFileURL
        let plist = try PropertyListSerialization.propertyList(from: Data(contentsOf: file), format: nil) as? [String: Any]
        return try #require(plist?["CFBundleIdentifier"] as? String)
    }

    @Test func onlyTheShippedAppMayNotify() throws {
        let app = try shipped()
        #expect(AppPaths.mayNotify(app: app, settings: app))
        #expect(!AppPaths.mayNotify(app: app, settings: "ai.shadowfetch.wireshadows.test.1a2b"), "a test profile")
        #expect(!AppPaths.mayNotify(app: app + ".test", settings: app), "a debug build")
        #expect(!AppPaths.mayNotify(app: "ai.shadowfetch.wireshadows", settings: "ai.shadowfetch.wireshadows"))
        #expect(!AppPaths.mayNotify(app: nil, settings: app))
        #expect(!AppPaths.mayNotify(), "a test runner")
    }

    private func article(_ title: String) -> Article {
        Article(id: "story", desk: .world, title: title, url: "https://example.org/story", source: "Fixture",
                published: Date(), summary: title, tweet: "", tweetChars: 0, hashtags: [], extra: [:])
    }

    private func settle(_ ready: () -> Bool) async throws {
        let limit = ContinuousClock.now + .seconds(10)
        while !ready() {
            try #require(ContinuousClock.now < limit, "Notices did not settle")
            try await Task.sleep(for: .milliseconds(20))
        }
    }

    @Test func aFollowedStoryUpdateReachesNotificationCenter() async throws {
        let folder = StudioTestSpace.root.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let journal = StoryStore(path: folder.appending(path: "stories.sqlite"))
        let first = try #require(try journal.ingest([article("Bridge closes")]).first)
        try journal.changeReader(first.id, revision: 1, .follow(true))

        let app = try shipped()
        let center = FakeCenter()
        let settings = SettingsStore(defaults: StudioTestSpace.makeDefaults())
        settings.notices.quiet = false
        let notices = ReaderNotices(settings: settings, journal: journal,
                                    destination: MacNoticeDelivery(available: AppPaths.mayNotify(app: app, settings: app), center: center))
        await notices.enable()
        #expect(center.asked == 1)
        #expect(settings.notices.enabled, "\(notices.status)")
        try await settle { !notices.processing }
        #expect(center.posted.isEmpty, "Nothing from before the switch was turned on")

        _ = try journal.ingest([article("Bridge reopens after repair")])
        notices.changed()
        try await settle { !center.posted.isEmpty && !notices.processing }
        let request = try #require(center.posted.first)
        #expect(center.posted.count == 1 && request.identifier == MacNoticeDelivery.identifier)
        #expect(request.content.body == "1 followed story updated")
        #expect(!(request.content.title + request.content.body).contains("Bridge"), "Headlines stay private")

        notices.disable()
        #expect(center.removed == [MacNoticeDelivery.identifier] && !settings.notices.enabled)
    }

    @Test func refusalLeavesTheSwitchOff() async throws {
        let folder = StudioTestSpace.root.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let center = FakeCenter()
        center.grant = false
        let settings = SettingsStore(defaults: StudioTestSpace.makeDefaults())
        let notices = ReaderNotices(settings: settings, journal: StoryStore(path: folder.appending(path: "stories.sqlite")),
                                    destination: MacNoticeDelivery(available: true, center: center))
        await notices.enable()
        #expect(center.asked == 1 && !settings.notices.enabled && !notices.status.isEmpty)
    }

    @Test func aTestProfileNeverTouchesNotificationCenter() async throws {
        let center = FakeCenter()
        let delivery = MacNoticeDelivery(available: false, center: center)
        #expect(try await !delivery.request())
        #expect(await !delivery.authorized())
        try await delivery.post(NoticeBatch(through: 1, matches: 1, updates: 0))
        delivery.clear()
        #expect(center.asked == 0 && center.posted.isEmpty && center.removed.isEmpty)
    }

    @Test func everyRoomsNoticeShowsAndOnlyWiresOpensWire() {
        for id in [MacNoticeDelivery.identifier, UUID().uuidString, "stream.problem"] {
            #expect(NoticeRouter.presentation(for: id).isSuperset(of: [.banner, .list]), "\(id)")
        }
        let router = NoticeRouter()
        var opened = 0
        router.receive(MacNoticeDelivery.identifier, open: true)
        router.receive(UUID().uuidString, open: true)
        router.connect { opened += 1 }
        #expect(opened == 1, "A click made before Wire was ready is kept")
        router.receive("stream.problem", open: true)
        router.receive(MacNoticeDelivery.identifier, open: false)
        #expect(opened == 1)
        router.receive(MacNoticeDelivery.identifier, open: true)
        #expect(opened == 2)
    }

    @Test func quietHoursCrossMidnight() {
        var policy = NoticePolicy()
        #expect(policy.isQuiet(hour: 23) && policy.isQuiet(hour: 6) && !policy.isQuiet(hour: 7))
        policy.quiet = false
        #expect(!policy.isQuiet(hour: 23))
        #expect(NoticePolicy.load(Data("{\"quiet\":true,\"start\":5,\"end\":5}".utf8)) == NoticePolicy())
    }
}
