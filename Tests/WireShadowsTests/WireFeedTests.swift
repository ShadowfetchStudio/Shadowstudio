import Foundation
import StudioTestSupport
import Testing
@testable import WireShadows

/// Stored sample feeds. Nothing here uses the network.
struct WireFeedTests {
    private func rss(_ item: String, channel: String = "") -> Data {
        Data("""
        <?xml version="1.0" encoding="UTF-8"?>
        <rss version="2.0" xmlns:media="http://search.yahoo.com/mrss/" xmlns:content="http://purl.org/rss/1.0/modules/content/"
         xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:atom="http://www.w3.org/2005/Atom" xmlns:itunes="http://www.itunes.com/dtds/podcast-1.0.dtd">
        <channel><title>Fixture</title>\(channel)<item>\(item)</item></channel></rss>
        """.utf8)
    }

    private static let story = "<title>Council approves budget</title><link>https://example.org/budget</link><description>The vote was 7 to 2.</description>"
    private static let photo = """
        <media:title>photo-1234.jpg</media:title><media:description>A crowd outside the hall.</media:description>
        <media:content url="https://example.org/p.jpg">Photo body</media:content><itunes:summary>Show notes</itunes:summary>
        <atom:link href="https://example.org/feed"/>
        """

    @Test(arguments: [story + photo, photo + story])
    func photoDetailsNeverReplaceTheStory(_ item: String) throws {
        let found = try #require(try RSSParser.parseChecked(data: rss(item)).first)
        #expect(found.title == "Council approves budget")
        #expect(found.summary == "The vote was 7 to 2.")
        #expect(found.link == "https://example.org/budget")
    }

    @Test func aStoryWithOnlyAPhotoTitleIsNotAStory() throws {
        #expect(try RSSParser.parseChecked(data: rss("<link>https://example.org/a</link>" + Self.photo)).isEmpty)
    }

    @Test func fullTextAndDublinCoreDatesStillCount() throws {
        let item = "<title>One</title><link>https://example.org/one</link><content:encoded><![CDATA[<p>Full &amp; free</p>]]></content:encoded><dc:date>2026-12-22T10:00:00Z</dc:date>"
        let found = try #require(try RSSParser.parseChecked(data: rss(item)).first)
        #expect(found.summary == "Full & free")
        #expect(found.date == "2026-12-22T10:00:00Z")
    }

    /// RSS items may carry only an Atom date. The namespace decides, whatever the prefix is called.
    @Test(arguments: [
        ("a10", "http://www.w3.org/2005/Atom", true), ("atom", "http://www.w3.org/2005/Atom", true),
        ("odd", "http://www.w3.org/2005/Atom", true), ("a10", "", true),
        ("atom", "http://search.yahoo.com/mrss/", false), ("photo", "http://search.yahoo.com/mrss/", false), ("odd", "", false)
    ])
    func anAtomDateDatesTheStoryAndNothingElse(_ prefix: String, _ namespace: String, _ counts: Bool) throws {
        let xmlns = namespace.isEmpty ? "" : " xmlns:\(prefix)=\"\(namespace)\""
        func parse(_ item: String, onDate: Bool = false) throws -> RSSItem {
            let date = "<\(prefix):updated\(onDate ? xmlns : "")>2025-01-02T09:39:21Z</\(prefix):updated>"
            let words = "<\(prefix):title>photo-1234.jpg</\(prefix):title><\(prefix):summary>A crowd</\(prefix):summary>"
            let text = "<rss version=\"2.0\"\(onDate ? "" : xmlns)><channel><item>" + words + date + item + Self.story + "</item></channel></rss>"
            return try #require(try RSSParser.parseChecked(data: Data(text.utf8)).first)
        }
        let found = try parse("")
        #expect(found.date == (counts ? "2025-01-02T09:39:21Z" : ""))
        #expect(found.title == "Council approves budget" && found.summary == "The vote was 7 to 2.")
        if !namespace.isEmpty { #expect(try parse("", onDate: true).date == (counts ? "2025-01-02T09:39:21Z" : "")) }
        // The item's own date wins, even when it comes second.
        #expect(try parse("<pubDate>Tue, 22 Dec 2026 10:00:00 GMT</pubDate>").date == "Tue, 22 Dec 2026 10:00:00 GMT")
    }

    /// The parser copies the prefixes in force for each element that declares one. The limit bounds that work,
    /// so this needs no clock.
    @Test func aFeedMadeOfPrefixesIsRefused() async throws {
        func declare(_ count: Int, _ name: String = "p") -> String {
            (0..<count).map { " xmlns:\(name)\($0)=\"https://example.org/\($0)\"" }.joined()
        }
        func feed(_ root: String, _ inside: String = "") -> Data {
            Data("<rss version=\"2.0\"\(root)><channel>\(inside)<item>\(Self.story)</item></channel></rss>".utf8)
        }
        let limit = RSSParser.prefixLimit
        #expect(try RSSParser.parseChecked(data: feed(declare(limit))).count == 1)
        #expect(throws: URLError(.cannotParseResponse)) { try RSSParser.parseChecked(data: feed(declare(limit + 1))) }

        // Nested elements add up, because each one's prefixes stay in force inside it.
        func nested(_ each: Int) -> String {
            (0..<32).map { "<x\(declare(each, "n\($0)x"))>" }.joined() + String(repeating: "</x>", count: 32)
        }
        #expect(try RSSParser.parseChecked(data: feed("", nested(limit / 32))).count == 1)
        #expect(throws: URLError(.cannotParseResponse)) { try RSSParser.parseChecked(data: feed("", nested(limit / 32 + 1))) }

        // Siblings don't. Real feeds declare the same few prefixes on every item.
        let siblings = (0..<1_000).map { "<x\(declare(5, "s\($0)x"))/>" }.joined()
        #expect(try RSSParser.parseChecked(data: feed("", siblings)).count == 1)

        let folder = StudioTestSpace.root.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let result = await RSSClient.fetch(desk: .world, lookbackHours: 24, maxItems: 5,
            store: FreshnessStore(path: folder.appending(path: "seen.sqlite")), feeds: [FeedSource(url: "https://example.org/feed", label: "Fixture")],
            preview: true) { [body = feed(declare(limit + 1))] _, _, _ in
            ConditionalResponse(notModified: false, data: body, etag: nil, lastModified: nil)
        }
        #expect(result.sourceErrors == ["Fixture · Not a supported RSS or Atom document."])
    }

    @Test func atomFeedsWorkWithAndWithoutAPrefix() throws {
        for p in ["", "a:"] {
            let xmlns = p.isEmpty ? "xmlns" : "xmlns:a"
            let data = Data("""
            <\(p)feed \(xmlns)="http://www.w3.org/2005/Atom" xmlns:media="http://search.yahoo.com/mrss/"><\(p)title>Fixture</\(p)title>
            <\(p)entry><\(p)title>Atom story</\(p)title><\(p)link rel="self" href="https://example.org/self"/>
            <\(p)link rel="alternate" type="text/html" href="https://example.org/atom"/><\(p)updated>2026-12-22T10:00:00Z</\(p)updated>
            <\(p)summary>Short text</\(p)summary><media:title>image.png</media:title></\(p)entry></\(p)feed>
            """.utf8)
            let found = try #require(try RSSParser.parseChecked(data: data).first)
            #expect(found.title == "Atom story")
            #expect(found.link == "https://example.org/atom")
            #expect(found.summary == "Short text")
            #expect(found.date == "2026-12-22T10:00:00Z")
        }
    }

    @Test func rdfFeedsWork() throws {
        let data = Data("""
        <rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#" xmlns="http://purl.org/rss/1.0/" xmlns:dc="http://purl.org/dc/elements/1.1/">
        <item><title>RDF story</title><link>https://example.org/rdf</link><dc:date>2026-12-22</dc:date></item></rdf:RDF>
        """.utf8)
        let found = try #require(try RSSParser.parseChecked(data: data).first)
        #expect(found.title == "RDF story" && found.date == "2026-12-22")
    }

    @Test(arguments: ["<rss><channel><item><title>Cut", "<html><body/></html>", "not xml", "",
                      "<!DOCTYPE rss [<!ENTITY a \"b\">]><rss><channel/></rss>"])
    func damagedInputIsRefused(_ text: String) {
        #expect(throws: (any Error).self) { try RSSParser.parseChecked(data: Data(text.utf8)) }
    }

    /// The whole path from a feed to a stored story, with a canned response.
    @Test func aStoredStoryKeepsItsOwnWordsAndDate() async throws {
        let folder = StudioTestSpace.root.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let date = Date().addingTimeInterval(-3600)
        let mail = DateFormatter()
        mail.locale = Locale(identifier: "en_US_POSIX")
        mail.timeZone = TimeZone(secondsFromGMT: 0)
        mail.dateFormat = "dd MMM yy HH:mm 'GMT'"
        let body = rss(Self.story + "<pubDate>\(mail.string(from: date))</pubDate>" + Self.photo)
        let feed = FeedSource(url: "https://example.org/feed.xml", label: "Fixture")
        let result = await RSSClient.fetch(desk: .world, lookbackHours: 12, maxItems: 5,
            store: FreshnessStore(path: folder.appending(path: "seen.sqlite")), feeds: [feed]) { _, _, _ in
            ConditionalResponse(notModified: false, data: body, etag: nil, lastModified: nil)
        }
        let article = try #require(result.articles.first)
        #expect(abs(try #require(article.published).timeIntervalSince(date)) < 60)
        let journal = StoryStore(path: folder.appending(path: "stories.sqlite"))
        let saved = try #require(try journal.ingest([article]).first)
        #expect(saved.title == "Council approves budget")
        #expect(saved.summary == "The vote was 7 to 2.")
    }

    private static let ten = Date(timeIntervalSince1970: 1_797_933_600)   // 22 December 2026, 10:00 UTC

    @Test(arguments: [
        "Tue, 22 Dec 2026 10:00:00 GMT", "Tue, 22 Dec 2026 10:00:00 +0000", "Tue, 22 Dec 2026 05:00:00 EST",
        "Tue, 22 Dec 2026 10:00 GMT", "Tue, 22 Dec 2026 12:00 +0200", "22 Dec 2026 10:00:00 +0000", "22 Dec 2026 10:00 GMT",
        "Tuesday, 22 Dec 2026 10:00:00 GMT", "Tue, 22 Dec 26 10:00:00 GMT", "22 Dec 26 10:00 +0000",
        "Tue, 22 Dec 2026 10:00:00", "22 Dec 2026 10:00", "  Tue, 22 Dec 2026 10:00:00 GMT\n",
        "2026-12-22T10:00:00Z", "2026-12-22T10:00:00.000Z", "2026-12-22T10:00:00+00:00", "2026-12-22T12:00:00+0200",
        "2026-12-22T10:00Z", "2026-12-22T12:00+02:00", "2026-12-22T12:00+0200", "2026-12-22T10:00:00",
        "2026-12-22T10:00:00.000", "2026-12-22T10:00", "2026-12-22 10:00:00 +0000", "2026-12-22 10:00:00", "2026-12-22 10:00"
    ])
    func validDatesAreRead(_ text: String) {
        #expect(DateStamp.parse(text) == Self.ten, "\(text)")
    }

    @Test func shortYearsAndPlainDays() {
        #expect(DateStamp.parse("2026-12-22") == Date(timeIntervalSince1970: 1_797_897_600))
        #expect(DateStamp.parse("Fri, 31 Dec 99 23:59:59 GMT") == Date(timeIntervalSince1970: 946_684_799))
        #expect(DateStamp.parse("Sat, 2 Jan 2027 00:00:00 GMT") == Date(timeIntervalSince1970: 1_798_848_000))
    }

    @Test(arguments: [
        "", "   ", "yesterday", "Tue", "22 Dec", "Dec 22", "Tue, 32 Dec 2026 10:00:00 GMT", "Tue, 22 Foo 2026 10:00:00 GMT",
        "Tue, 22 Dec 2026 25:00:00 GMT", "Tue, 22 Dec 2026 10:61 GMT", "Tue, 22 Dec 2026 10:00:00 Nowhere",
        "Xyz, 22 Dec 2026 10:00:00 GMT", "2026-13-01", "2026-02-30", "2026-12-22T99:00Z", "2026-12-22Tnoon",
        "26-12-22", "0026-12-22x", "2026-12-22T10:00 later", "1797933600"
    ])
    func invalidDatesStayUndated(_ text: String) {
        #expect(DateStamp.parse(text) == nil, "\(text)")
    }
}
