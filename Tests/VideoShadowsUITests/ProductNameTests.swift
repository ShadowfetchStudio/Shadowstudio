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
    static let pending: Set<String> = []

    /// Text that must keep an old name, and why.
    static let allowed: [String: String] = [
        "Import, VideoShadows or VideoBot": "names the apps whose downloads can be imported",
        "Application Support/WireShadows": "existing folder",
        "Application\\\\ Support/WireShadows": "existing folder",
        "WireShadows RSS 1\\n": "stored format",
        "SnapShadows Clipboard": "existing folder",
        "\"Replay_StreamShadows_\"": "finds replays saved by earlier versions",
        "SnapShadows-": "temporary file, renamed when the capture is saved",
        "WireShadows-Library.id": "existing record file",
        ".WireShadows-": "hidden temporary folder",
        "Import into a new WireShadows library": "migration wording",
        "WireShadows-Import.json": "existing record file",
        "WireShadows folder": "migration wording",
        "private WireShadows directory": "migration wording",
    ]

    /// A literal reads as text when it has a space, or is a file name or the start of one.
    /// Every line of a multi-line literal is text.
    static func displayedNames(in source: String) -> [String] {
        let name = /(?:Video|Wire|Clip|Snap|Voice|Stream)Shadows/
        // An allowed phrase excuses itself, not the rest of its line.
        func namesOldApp(_ text: String) -> Bool {
            allowed.keys.reduce(text) { $0.replacingOccurrences(of: $1, with: "") }.contains(name)
        }
        var inBlock = false
        return source.split(separator: "\n", omittingEmptySubsequences: false).flatMap { line -> [String] in
            let isComment = line.drop(while: \.isWhitespace).hasPrefix("//")
            let changesBlock = (inBlock || !isComment) && line.components(separatedBy: "\"\"\"").count.isMultiple(of: 2)
            defer { if changesBlock { inBlock.toggle() } }
            if inBlock, !changesBlock { return namesOldApp(String(line)) ? [line.trimmingCharacters(in: .whitespaces)] : [] }
            guard !isComment else { return [] }
            return line.matches(of: /"(?:[^"\\]|\\.)*"/).compactMap { match in
                let text = String(match.output)
                guard namesOldApp(text), !line[..<match.range.lowerBound].hasSuffix("DispatchQueue(label: "),
                      text.contains(" ") || text.contains(/\.(?:csv|json|sqlite3|txt|opml)"/) || text.contains("Downloads/")
                        || text.contains(/Shadows[_-]/) else { return nil }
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

    /// Wire installs this file for agents. Its folder and the bridge's `app` value keep the old name.
    @Test func theAgentSkillUsesCurrentNames() throws {
        let skill = Self.sources.deletingLastPathComponent().appending(path: "Resources/SKILL.md")
        let kept = /Application\\? Support\/WireShadows|field `app` is now `WireShadows`/
        for line in try String(contentsOf: skill, encoding: .utf8).split(separator: "\n") {
            #expect(!line.replacing(kept, with: "").contains("WireShadows"), "\(line)")
        }
    }

    @Test func theScanSeesTextAndIgnoresIdentifiers() {
        #expect(Self.displayedNames(in: #"Text("Open the WireShadows guide")"#).count == 1)
        #expect(Self.displayedNames(in: #"Panels.save(name: "VideoShadows.csv")"#).count == 1)
        #expect(Self.displayedNames(in: #"folder.appendingPathComponent("StreamShadows_\(stamp).\(type)")"#).count == 1)
        #expect(Self.displayedNames(in: #"Text("Keep the Replay_StreamShadows_ prefix.")"#).count == 1)
        #expect(Self.displayedNames(in: #"let id = "SnapShadows.Preview" // The SnapShadows window"#).isEmpty)
        #expect(Self.displayedNames(in: #"DispatchQueue(label: "VoiceShadows engine events")"#).isEmpty)
        #expect(Self.displayedNames(in: #"Text("Open WireShadows from the WireShadows folder")"#).count == 1)
        // Text blocks, including a quoted word, a line that starts like a comment, and the code after the block.
        let block = "let sample = \"\"\"\n    Testing VoiceShadows.\n    // SnapShadows\n    A \"plain\" line.\n    \"\"\"\n// ClipShadows\nlet id = \"WireShadows\""
        #expect(Self.displayedNames(in: block) == ["Testing VoiceShadows.", "// SnapShadows"])
    }

    @Test func newDownloadsUseTheStudioFolder() {
        #expect(OutputOptions().destination.hasSuffix("/Downloads/Shadow Studio"))
    }
}
