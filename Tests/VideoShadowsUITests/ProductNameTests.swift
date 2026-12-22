import Foundation
import Testing
@testable import VideoShadowsCore

/// SS-048. Customers see Shadow Studio and its room names. The six old app names may remain in identifiers,
/// existing folders and formats, and in wording about importing from an old app.
@Suite("Product names")
struct ProductNameTests {
    static let sources = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().appending(path: "Sources")

    /// Rooms whose text is corrected in their own change. Remove a room here once its change is merged.
    static let pending: Set<String> = ["WireShadows", "VoiceShadows", "StreamShadows", "ClipShadows", "SnapShadows"]

    /// Text that must keep an old name, and why.
    static let allowed: [String: String] = [
        "Import, VideoShadows or VideoBot": "names the apps whose downloads can be imported",
        "Application Support/WireShadows": "existing folder",
        "Application\\\\ Support/WireShadows": "existing folder",
        "WireShadows RSS 1\\n": "stored format",
        "SnapShadows Clipboard": "existing folder",
        "Replay_StreamShadows_": "existing file names",
        "Import into a new WireShadows library": "migration wording",
        "WireShadows folder": "migration wording",
        "private WireShadows directory": "migration wording",
    ]

    /// A literal reads as text when it has a space, or is a file name offered to the customer.
    static func displayedNames(in source: String) -> [String] {
        let name = /(?:Video|Wire|Clip|Snap|Voice|Stream)Shadows/
        return source.split(separator: "\n", omittingEmptySubsequences: false).flatMap { line -> [String] in
            guard !line.drop(while: \.isWhitespace).hasPrefix("//") else { return [] }
            return line.matches(of: /"(?:[^"\\]|\\.)*"/).compactMap { match in
                let text = String(match.output)
                guard text.contains(name), !line[..<match.range.lowerBound].hasSuffix("DispatchQueue(label: "),
                      text.contains(" ") || text.contains(/\.(?:csv|json|sqlite3|txt|opml)"/) || text.contains("Downloads/"),
                      !allowed.keys.contains(where: text.contains) else { return nil }
                return text
            }
        }
    }

    @Test func displayedTextUsesCurrentNames() throws {
        let files = try #require(FileManager.default.enumerator(at: Self.sources, includingPropertiesForKeys: nil))
        var scanned = 0
        for case let file as URL in files where file.pathExtension == "swift" {
            let path = file.pathComponents.drop { $0 != "Sources" }.dropFirst()
            scanned += 1
            for text in Self.displayedNames(in: try String(contentsOf: file, encoding: .utf8)) {
                let place = "\(path.joined(separator: "/")): \(text)"
                if Self.pending.contains(path.first ?? "") {
                    withKnownIssue("Corrected in that room's change", isIntermittent: true) { Issue.record("\(place)") }
                } else {
                    Issue.record("\(place)")
                }
            }
        }
        #expect(scanned > 100)
    }

    @Test func theScanSeesTextAndIgnoresIdentifiers() {
        #expect(Self.displayedNames(in: #"Text("Open the WireShadows guide")"#).count == 1)
        #expect(Self.displayedNames(in: #"Panels.save(name: "VideoShadows.csv")"#).count == 1)
        #expect(Self.displayedNames(in: #"let id = "SnapShadows.Preview" // The SnapShadows window"#).isEmpty)
        #expect(Self.displayedNames(in: #"DispatchQueue(label: "VoiceShadows engine events")"#).isEmpty)
    }

    @Test func newDownloadsUseTheStudioFolder() {
        #expect(OutputOptions().destination.hasSuffix("/Downloads/Shadow Studio"))
    }
}
