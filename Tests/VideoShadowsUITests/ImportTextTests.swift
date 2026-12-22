import Foundation
import Testing

/// SS-009 and SS-022: how Import's words look, and what they promise.
@Suite("Import text")
struct ImportTextTests {
    static func sources() throws -> [(name: String, text: String)] {
        let files = try FileManager.default.contentsOfDirectory(at: ProductNameTests.sources.appending(path: "VideoShadowsUI"),
                                                                includingPropertiesForKeys: nil)
        return try files.filter { $0.pathExtension == "swift" }.map { ($0.lastPathComponent, try String(contentsOf: $0, encoding: .utf8)) }
    }

    /// Lines that color words with a vivid system color. Symbols may keep theirs.
    static func vividWords(in source: String) -> [String] {
        let vivid = /foregroundStyle\([^\n]*\.(?:orange|red|green|yellow)\b/
        var words = false
        return source.split(separator: "\n").compactMap { line in
            let code = line.trimmingCharacters(in: .whitespaces)
            // A line that starts with a dot still styles the view above it.
            if !code.hasPrefix(".") {
                let head = code.prefix(upTo: code.firstRange(of: "foregroundStyle(")?.lowerBound ?? code.endIndex)
                let last = [("Text(", true), ("Label(", true), ("Image(", false)].compactMap { name, isText in
                    head.ranges(of: name).last.map { ($0.lowerBound, isText) }
                }.max { $0.0 < $1.0 }
                words = last?.1 ?? false
            }
            return words && code.contains(vivid) ? code : nil
        }
    }

    @Test func problemWordsUseReadableInks() throws {
        let sources = try Self.sources()
        #expect(sources.count > 5)
        for (name, text) in sources {
            for line in Self.vividWords(in: text) { Issue.record("\(name): \(line)") }
        }
    }

    @Test func theScanSeparatesWordsFromSymbols() {
        #expect(Self.vividWords(in: "Label(\"a\", systemImage: \"b\")\n    .foregroundStyle(.orange)").count == 1)
        #expect(Self.vividWords(in: "Section { Text(\"a\").foregroundStyle(ok ? .green : .red) }").count == 1)
        #expect(Self.vividWords(in: "Text(\"a\")\nImage(systemName: \"b\")\n    .foregroundStyle(.orange)").isEmpty)
        #expect(Self.vividWords(in: "Text(\"a\").foregroundStyle(StudioInk.warning)").isEmpty)
    }

    /// UX-S8: the Mac's own secondary gray reads at about 3.95:1 on a light page.
    @Test func emptyPagesUseTheReadableGray() throws {
        for (name, text) in try Self.sources() {
            // A page with buttons styles its title and its description, because the buttons would take the color too.
            let parts = text.components(separatedBy: "ContentUnavailableView").dropFirst()
            for part in parts {
                let page = part.prefix(700)
                if page.hasPrefix(" {") {
                    let words = page.components(separatedBy: "} actions: {")[0]
                    #expect(words.components(separatedBy: ".foregroundStyle(StudioInk.secondary)").count == 3, "\(name): \(words)")
                } else {
                    #expect(page.prefix { $0 != "}" }.contains(".emptyPageInk()"), "\(name): \(page)")
                }
            }
        }
        let discover = try #require(try Self.sources().first { $0.name == "DiscoverView.swift" }).text
        // Rows keep the system color, which turns white when a row is selected.
        #expect(discover.components(separatedBy: ".foregroundStyle(.secondary)").count - 1 == 1)
        #expect(discover.contains("Text(candidate.url).font(.caption).foregroundStyle(.secondary)"))
    }

    @Test func thePrivacyStatementCoversImportOnly() throws {
        let settings = try #require(try Self.sources().first { $0.name == "SettingsView.swift" }).text
        #expect(!settings.contains("contacts only"))
        #expect(settings.contains("Import contacts the sites you"))
        #expect(settings.contains("embedded players"))
    }
}
