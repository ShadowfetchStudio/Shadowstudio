import AppKit
import SwiftUI
import Testing
@testable import WireShadows

/// Words must read at 4.5:1 in light and dark.
@MainActor
struct WireContrastTests {
    private func luminance(_ color: NSColor) throws -> Double {
        let c = try #require(color.usingColorSpace(.sRGB))
        func linear(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(c.redComponent) + 0.7152 * linear(c.greenComponent) + 0.0722 * linear(c.blueComponent)
    }

    private func ratio(_ a: Double, _ b: Double) -> Double { (max(a, b) + 0.05) / (min(a, b) + 0.05) }

    @Test(arguments: [NSAppearance.Name.aqua, .darkAqua])
    func statusColoursReadOnEveryWireBackground(_ name: NSAppearance.Name) throws {
        let appearance = try #require(NSAppearance(named: name))
        let window = name == .aqua ? NSColor(srgbRed: 0.925, green: 0.925, blue: 0.925, alpha: 1) : .windowBackgroundColor
        var result = Result<Void, Error>.success(())
        appearance.performAsCurrentDrawingAppearance {
            result = Result {
                for (label, ink) in [("success", Theme.success), ("warning", Theme.warning), ("danger", Theme.danger),
                                     ("medium", Theme.textMed)] {
                    let text = try luminance(NSColor(ink))
                    for (place, back) in [("paper", NSColor(Theme.paper)), ("card", NSColor(Theme.bgCard)), ("window", window),
                                          ("list", .controlBackgroundColor), ("field", .textBackgroundColor)] {
                        let value = ratio(text, try luminance(back))
                        #expect(value >= 4.5, "\(label) on \(place) is \(value)")
                    }
                }
            }
        }
        try result.get()
    }

    /// The system's vivid colours suit a symbol or a wash, not words on a light background.
    @Test(arguments: ["orange", "red", "green"])
    func vividColoursAreOnlyForSymbolsAndWashes(_ name: String) throws {
        let vivid = try #require(["orange": NSColor.systemOrange, "red": .systemRed, "green": .systemGreen][name])
        let light = try #require(NSAppearance(named: .aqua))
        var measured = Result<[Double], Error>.success([])
        light.performAsCurrentDrawingAppearance {
            measured = Result {
                let window = NSColor(srgbRed: 0.925, green: 0.925, blue: 0.925, alpha: 1)
                return try [NSColor(Theme.bgCard), window].map { ratio(try luminance(vivid), try luminance($0)) }
            }
        }
        let values = try measured.get()
        #expect(values.allSatisfy { $0 < 4.5 }, "If this fails, words may use \(name) again: \(values)")

        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("Sources/WireShadows")
        var checked = 0
        for file in try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        where file.pathExtension == "swift" {
            checked += 1
            for (index, line) in try String(contentsOf: file, encoding: .utf8).components(separatedBy: "\n").enumerated()
            where line.contains("foregroundStyle(.\(name))") {
                #expect(line.contains("Image(systemName:"), "\(file.lastPathComponent):\(index + 1) \(name) on card and window is \(values)")
            }
        }
        #expect(checked > 20)
    }

    /// The system's own empty page draws its words in a grey below 4.5:1.
    @Test func everyEmptyPageUsesTheReadableOne() throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("Sources/WireShadows")
        var pages = 0
        for file in try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        where file.pathExtension == "swift" && file.lastPathComponent != "EmptyPage.swift" {
            let text = try String(contentsOf: file, encoding: .utf8)
            #expect(!text.contains("ContentUnavailableView"), "\(file.lastPathComponent)")
            pages += text.components(separatedBy: "EmptyPage(").count - 1
        }
        #expect(pages >= 14)
    }

    /// Measured on the drawn view, because the system's own placeholder grey is too faint.
    @Test(arguments: [NSAppearance.Name.aqua, .darkAqua])
    func theInspectorPlaceholderReads(_ name: NSAppearance.Name) async throws {
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: 400), styleMask: [.borderless],
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        window.appearance = NSAppearance(named: name)
        let view = NSHostingView(rootView: StoryInspector.placeholder.frame(width: 300, height: 400).background(Theme.bgCard))
        window.contentView = view
        view.layoutSubtreeIfNeeded()
        try await Task.sleep(for: .milliseconds(200))
        let map = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
        view.cacheDisplay(in: view.bounds, to: map)
        let back = try luminance(try #require(map.colorAt(x: 2, y: 2)))
        // The strongest pixel in each band of rows: the symbol, the title, then the lines of text.
        var bands: [Double] = [], inside = false
        for y in 0..<map.pixelsHigh {
            var best = 1.0
            for x in 0..<map.pixelsWide { best = max(best, ratio(try luminance(try #require(map.colorAt(x: x, y: y))), back)) }
            if best > 1.3 {
                if inside { bands[bands.count - 1] = max(bands[bands.count - 1], best) } else { bands.append(best) }
            }
            inside = best > 1.3
        }
        // The first band is the symbol. It is decoration: the title beside it says the same.
        #expect(bands.count >= 3)
        for value in bands.dropFirst() { #expect(value >= 4.5, "words: \(bands)") }
    }
}
