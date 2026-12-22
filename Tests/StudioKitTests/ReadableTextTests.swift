import AppKit
import StudioKit
import SwiftUI
import Testing

/// Words in every room must read at 4.5:1. The Mac's own grays do not in light mode.
@MainActor
struct ReadableTextTests {
    /// Grays that stay, because they do not color words.
    static let allowed: [(file: String, code: String, count: Int, reason: String)] = [
        ("SnapShadows/Features/MenuBar/CapturePopover.swift", ".foregroundStyle(.secondary)", 2, "Settings and More options buttons, symbols only"),
        ("VideoShadowsUI/Components.swift", "case .queued, .cancelled: .secondary", 1, "status symbol beside its words"),
        ("VoiceShadows/VoiceShadowsApp.swift", "case .busy, .checking: .secondary", 1, "engine symbol beside its words"),
        ("WireShadows/ReaderListView.swift", ".foregroundStyle(canMark ? Color.secondary : Color(nsColor: .tertiaryLabelColor))", 1, "Mark All as Read button, symbol only"),
        ("WireShadows/ReaderListView.swift", ".labelStyle(.iconOnly).font(.title3).foregroundStyle(reader.filters.active ? Color.accentColor : .secondary)", 1, "Filters button, symbol only")
    ]

    static let gray = /(?:secondary|tertiary|quaternary)LabelColor|placeholderTextColor|(?:^|[^A-Za-z)])(?:Color|HierarchicalShapeStyle)?\.(?:secondary|tertiary|quaternary|gray)\b/

    static func sources() throws -> [(name: String, text: String)] {
        let root = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: "Sources").resolvingSymlinksInPath()
        let files = try #require(FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil))
        return try files.compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }.map {
            (String($0.resolvingSymlinksInPath().path.dropFirst(root.path.count + 1)), try String(contentsOf: $0, encoding: .utf8))
        }.sorted { $0.name < $1.name }
    }

    /// Lines that use a system gray for something other than a symbol, a line or a filled shape.
    static func grayWords(in source: String) -> [String] {
        var symbol = false
        return source.split(separator: "\n").compactMap { line in
            let code = line.trimmingCharacters(in: .whitespaces)
            if code.hasPrefix("//") { return nil }
            let match = code.firstMatch(of: gray)
            // A line that starts with a dot still styles the view above it.
            if !code.hasPrefix(".") {
                let head = code.prefix(upTo: match?.range.lowerBound ?? code.endIndex)
                let last = [("Text(", false), ("Label(", false), ("Image(", true)].compactMap { name, isSymbol in
                    head.ranges(of: name).last.map { ($0.lowerBound, isSymbol) }
                }.max { $0.0 < $1.0 }
                symbol = last?.1 ?? false
            }
            guard match != nil, !symbol else { return nil }
            let drawn = /\.(?:fill|stroke|strokeBorder|background|border|color)\([^\n]*(?:secondary|tertiary|quaternary|gray)/
            return code.contains(drawn) && !code.contains("foregroundStyle(") ? nil : code
        }
    }

    @Test func systemGraysAreNotUsedForWordsInAnyRoom() throws {
        let sources = try Self.sources()
        #expect(sources.count > 150)
        var left = Self.allowed.map(\.count)
        for (name, text) in sources {
            for line in Self.grayWords(in: text) {
                if let i = Self.allowed.indices.first(where: { left[$0] > 0 && Self.allowed[$0].file == name && line.contains(Self.allowed[$0].code) }) {
                    left[i] -= 1
                } else { Issue.record("\(name): \(line)") }
            }
        }
        for (i, count) in left.enumerated() where count > 0 {
            Issue.record("Remove this unused exception: \(Self.allowed[i].file), \(Self.allowed[i].reason)")
        }
    }

    /// The reason for the scan. If this fails, words may use the Mac's grays again.
    @Test func theSystemGraysAreTooFaintOnWhite() throws {
        var values: [Double] = []
        try #require(NSAppearance(named: .aqua)).performAsCurrentDrawingAppearance {
            values = [NSColor.secondaryLabelColor, .tertiaryLabelColor].compactMap { $0.usingColorSpace(.sRGB) }.map { c in
                // Black at some opacity over white.
                let v = 1 - c.alphaComponent * (1 - c.redComponent)
                return 1.05 / ((v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)) + 0.05)
            }
        }
        #expect(values.count == 2 && values.allSatisfy { $0 < 4.5 }, "\(values)")
    }

    @Test func theScanSeparatesWordsFromSymbolsAndShapes() {
        #expect(Self.grayWords(in: "Text(\"a\")\n    .font(.caption)\n    .foregroundStyle(.secondary)").count == 1)
        #expect(Self.grayWords(in: "Image(systemName: \"a\")\nText(\"b\").foregroundStyle(on ? .primary : .secondary)").count == 1)
        #expect(Self.grayWords(in: "}.foregroundStyle(.secondary)").count == 1)
        #expect(Self.grayWords(in: "Text(\"a\").foregroundColor(Color.gray)").count == 1)
        #expect(Self.grayWords(in: "Image(systemName: \"b\")\n    .foregroundStyle(.tertiary)").isEmpty)
        #expect(Self.grayWords(in: "Rectangle().fill(.quaternary)").isEmpty)
        #expect(Self.grayWords(in: "Text(\"a\").foregroundStyle(StudioInk.secondary)").isEmpty)
    }

    /// The system draws section footers and empty pages in the same gray unless told otherwise.
    @Test func footersAndEmptyPagesUseTheReadableInk() throws {
        let ink = /StudioInk\.secondary|StudioStyle\.secondaryInk|\.formFooter\(\)/
        var footers = 0, pages = 0
        for (name, text) in try Self.sources() where name != "WireShadows/EmptyPage.swift" {
            let lines = text.components(separatedBy: "\n")
            for (i, line) in lines.enumerated() where line.contains("} footer: {") {
                let end = String(line.prefix { $0 == " " }) + "}"
                let block = lines[(i + 1)...].prefix { !$0.hasPrefix(end) }.joined(separator: "\n")
                footers += 1
                #expect(block.contains(ink), "\(name):\(i + 1)")
            }
            for part in text.components(separatedBy: "ContentUnavailableView").dropFirst() {
                pages += 1
                if part.hasPrefix(" {") {
                    let words = part.components(separatedBy: "} actions: {")[0]
                    #expect(words.ranges(of: ink).count >= 2, "\(name): \(words.prefix(200))")
                } else {
                    #expect(part.prefix { $0 != "}" }.contains(".emptyPageInk()"), "\(name): \(part.prefix(120))")
                }
            }
        }
        #expect(footers > 30 && pages > 25)
    }

    /// The readable form style would make a button in the row look turned off.
    @Test func formRowsWithControlsKeepTheSystemStyle() throws {
        var rows = 0
        for (name, text) in try Self.sources() where !name.hasPrefix("StudioKit/") {
            let lines = text.components(separatedBy: "\n")
            for (i, line) in lines.enumerated() where line.contains(/\bLabeledContent(?:\(.*\))? \{$/) {
                let end = String(line.prefix { $0 == " " }) + "}"
                let first = lines[(i + 1)...].firstIndex { $0.hasPrefix(end) } ?? i
                guard lines[i...first].contains(where: { $0.contains(/\b(?:Button|Link|Toggle|Stepper|TextField|Menu|Picker|KeyCap)[ (]/) }) else { continue }
                rows += 1
                let close = lines[first...].first { $0.hasPrefix(end) && !$0.hasSuffix("{") }
                #expect(close?.contains(".controlRow()") == true, "\(name):\(i + 1)")
            }
        }
        #expect(rows > 10)
    }

    /// A material, glass or a popover takes its tone from what is behind it, such as a video or another app. No ink reads
    /// at 4.5:1 on all of them, and the scans above cannot see it. Words need a solid surface. `.bar` is solid.
    static let seeThrough: [(file: String, count: Int, reason: String)] = [
        ("ClipShadows/ClipShadowsApp.swift", 1, "library pane, always over the window's own page"),
        ("SnapShadows/Features/Preview/QuickPreview.swift", 2, "close and play buttons, symbols only"),
        ("StreamShadows/UI/Components/StudioControls.swift", 1, "the quick actions put a solid surface under it"),
        ("VoiceShadows/VoiceShadowsApp.swift", 1, "drop message, always over the window's own page")
    ]

    @Test func wordsSitOnSolidSurfaces() throws {
        var popovers = 0
        for (name, text) in try Self.sources() where !name.hasPrefix("StudioKit/") {
            let lines = text.split(separator: "\n").filter { !$0.contains(/^\s*\/\//) }
            let found = lines.filter { $0.contains(/\.(?:ultraThin|thin|regular|thick|ultraThick)Material\b|\.glassEffect\(/) }
            #expect(found.count == Self.seeThrough.first { $0.file == name }?.count ?? 0, "\(name): \(found)")
            let opened = lines.count { $0.contains(".popover(") }
            popovers += opened
            #expect(lines.count { $0.contains(".solidPopover()") } == opened, "\(name)")
        }
        #expect(popovers > 5)
    }

    private final class KeyWindow: NSWindow {
        override var isKeyWindow: Bool { true }
        override var isMainWindow: Bool { true }
        override var canBecomeKey: Bool { true }
    }

    /// Measured on drawn rows: the middle one is selected, as it is when the list has focus.
    @Test(arguments: [NSAppearance.Name.aqua, .darkAqua], ["list", "sidebar", "table"])
    func rowDetailsReadWhenSelected(_ name: NSAppearance.Name, _ kind: String) async throws {
        struct Row: Identifiable { let id: Int }
        let rows = [Row(id: 0), Row(id: 1), Row(id: 2)]
        @ViewBuilder var list: some View {
            switch kind {
            case "table": Table(rows, selection: .constant(1)) { TableColumn("Name") { _ in Text("████").rowDetail() } }
            case "sidebar": List(rows, selection: .constant(1)) { _ in Text("████").rowDetail() }.listStyle(.sidebar)
            default: List(rows, selection: .constant(1)) { _ in Text("████").rowDetail() }
            }
        }
        _ = NSApplication.shared
        let window = KeyWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: 200), styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        window.appearance = NSAppearance(named: name)
        let view = NSHostingView(rootView: list.frame(width: 300, height: 200))
        window.contentView = view
        view.layoutSubtreeIfNeeded()
        try await Task.sleep(for: .milliseconds(300))
        func table(in view: NSView) -> NSTableView? { view as? NSTableView ?? view.subviews.lazy.compactMap(table).first }
        let native = try #require(table(in: view))
        window.makeFirstResponder(native)
        try await Task.sleep(for: .milliseconds(300))
        let map = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
        view.cacheDisplay(in: view.bounds, to: map)
        let scale = CGFloat(map.pixelsWide) / view.bounds.width
        func luminance(_ x: CGFloat, _ y: CGFloat) throws -> Double {
            let c = try #require(map.colorAt(x: Int(x * scale), y: Int(y * scale))?.usingColorSpace(.sRGB))
            func linear(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
            return 0.2126 * linear(c.redComponent) + 0.7152 * linear(c.greenComponent) + 0.0722 * linear(c.blueComponent)
        }
        #expect(native.selectedRowIndexes == [1])
        for row in 0..<3 {
            let frame = view.convert(native.rect(ofRow: row), from: native)
            let back = try luminance(frame.maxX - 40, frame.midY)
            var best = 1.0
            for x in stride(from: frame.minX + 4, to: frame.minX + 60, by: 1) {
                let word = try luminance(x, frame.midY)
                best = max(best, (max(word, back) + 0.05) / (min(word, back) + 0.05))
            }
            #expect(best >= 4.5, "\(kind) \(name.rawValue) row \(row) is \(best)")
        }
    }
}
