#if DEBUG
import AppKit
import StudioTestSupport
import SwiftUI
import Testing
@testable import WireShadows

/// Draws the real room and measures the picture. The window's declared appearance is not evidence:
/// it was right while the content was wrong.
@MainActor @Suite(.serialized)
struct WireAppearanceTests {
    /// Every read of the shared profile must happen after this.
    private static let home: URL = {
        let folder = StudioTestSpace.root.appending(path: "wire-room-" + UUID().uuidString, directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        setenv("WIRESHADOWS_HOME", folder.appending(path: "wire").path, 1)
        return folder
    }()

    private final class Stage: ObservableObject { @Published var wire = false }

    /// Like the shell: one window, with a dark room first and then Wire.
    private struct Shell: View {
        @ObservedObject var stage: Stage
        let desk: NewsDesk
        var body: some View {
            HStack(spacing: 0) {
                Color.gray.frame(width: 60)
                ZStack {
                    Color(nsColor: .windowBackgroundColor).opacity(stage.wire ? 0 : 1)
                        .preferredColorScheme(stage.wire ? nil : .dark)
                    if stage.wire {
                        // The room keeps its inspector switch in scene storage, which a test window
                        // has not got. Show the same inspector beside it.
                        desk.workspace { true }.inspector(isPresented: .constant(true)) {
                            if let reader = desk.session.reader { FollowingInspector(reader: reader) }
                        }
                    }
                }
            }
        }
    }

    private struct FollowingInspector: View {
        @ObservedObject var reader: ReaderModel
        var body: some View { StoryInspector(reader: reader, item: reader.selected) }
    }

    private struct Picture {
        let map: NSBitmapImageRep
        /// Relative luminance of each pixel in a part of the window, given as fractions from the top left.
        func luminance(_ area: CGRect) -> [Double] {
            var values: [Double] = []
            func linear(_ c: Double) -> Double { c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
            for y in Int(area.minY * Double(map.pixelsHigh))..<Int(area.maxY * Double(map.pixelsHigh)) {
                for x in Int(area.minX * Double(map.pixelsWide))..<Int(area.maxX * Double(map.pixelsWide)) {
                    guard let c = map.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) else { continue }
                    values.append(0.2126 * linear(c.redComponent) + 0.7152 * linear(c.greenComponent) + 0.0722 * linear(c.blueComponent))
                }
            }
            return values.sorted()
        }
        /// The commonest shade is the background.
        func background(_ area: CGRect) -> Double { let v = luminance(area); return v[v.count / 2] }
        func contrast(_ area: CGRect) -> Double {
            let v = luminance(area), back = v[v.count / 2]
            return max((v[v.count - 1] + 0.05) / (back + 0.05), (back + 0.05) / (v[0] + 0.05))
        }
    }

    private func picture(_ window: NSWindow) throws -> Picture {
        let view = try #require(window.contentView)
        // A window that nobody can see gets no frames, so SwiftUI does not redraw its columns.
        // Ask for each one, as the display would.
        func frame(_ view: NSView) { view.needsLayout = true; view.needsDisplay = true; view.subviews.forEach(frame) }
        for _ in 0..<2 { frame(view); view.layoutSubtreeIfNeeded(); view.displayIfNeeded() }
        let map = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
        view.cacheDisplay(in: view.bounds, to: map)
        let context = try #require(NSGraphicsContext(bitmapImageRep: map))
        window.effectiveAppearance.performAsCurrentDrawingAppearance {
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = context
            window.backgroundColor.setFill()
            NSRect(origin: .zero, size: map.size).fill(using: .destinationOver)
            NSGraphicsContext.restoreGraphicsState()
        }
        if let folder = ProcessInfo.processInfo.environment["STUDIO_WIRE_PICTURES"] {
            try map.representation(using: .png, properties: [:])?
                .write(to: URL(fileURLWithPath: folder).appending(path: UUID().uuidString + ".png"))
        }
        return Picture(map: map)
    }

    private func until(_ what: String, _ ready: () -> Bool) async throws {
        let limit = ContinuousClock.now + .seconds(10)
        while !ready() {
            try #require(ContinuousClock.now < limit, "Waited 10 seconds: \(what)")
            try await Task.sleep(for: .milliseconds(20))
        }
    }

    // Fractions of the window, from the top left.
    private let reader = CGRect(x: 0.50, y: 0.1, width: 0.22, height: 0.6)
    private let sidebar = CGRect(x: 0.07, y: 0.45, width: 0.08, height: 0.4)
    private let inspector = CGRect(x: 0.82, y: 0.1, width: 0.16, height: 0.6)

    @Test func wireIsFullyLightOnALightMacAfterADarkRoom() async throws {
        _ = Self.home
        _ = NSApplication.shared
        let prior = NSApp.appearance
        defer { NSApp.appearance = prior }
        NSApp.appearance = NSAppearance(named: .aqua)
        try #require(AppPaths.profile.path.hasPrefix(Self.home.path))
        let settings = SettingsStore.shared
        settings.appearance = .system
        defer {
            settings.appearance = .system
            UserDefaults.standard.removePersistentDomain(forName: AppPaths.bundleId)
        }

        let desk = NewsDesk()
        desk.openOfflineFixture()
        defer { desk.shutdown() }
        let engine = try #require(desk.session.engine), model = try #require(desk.session.reader)
        try await until("the library opened") { !engine.isRestoring }
        engine.articles = try engine.stories.ingest([Article(id: "story", desk: .world, title: "Bridge closes for repair",
            url: "https://example.org/story", source: "Fixture Gazette", published: Date(), summary: "Traffic uses the old road.",
            tweet: "", tweetChars: 0, hashtags: [], extra: [:])])
        let stage = Stage()
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1410, height: 820),
                              styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentViewController = NSHostingController(rootView: Shell(stage: stage, desk: desk))
        window.setContentSize(NSSize(width: 1410, height: 820))
        // Behind everything. The window server still draws it.
        window.orderBack(nil)
        defer { window.close() }
        try await Task.sleep(for: .seconds(1))
        #expect(window.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua)

        stage.wire = true
        try await Task.sleep(for: .seconds(1))
        try await until("the story appeared") { !model.items.isEmpty }
        model.select(model.items.first?.id)

        for pause in [0.5, 1.5, 3.0] {
            try await Task.sleep(for: .seconds(pause))
            let now = try picture(window)
            #expect(now.background(reader) > 0.7, "reader \(now.background(reader))")
            #expect(now.background(inspector) > 0.7, "inspector \(now.background(inspector))")
            #expect(now.contrast(inspector) >= 4.5, "inspector text \(now.contrast(inspector))")
            #expect(now.contrast(reader) >= 4.5, "reader text \(now.contrast(reader))")
            #expect(now.contrast(sidebar) >= 4.5, "sidebar text \(now.contrast(sidebar))")
        }

        // The inspector's content is never updated again in a test window, not even with a new identity,
        // so the live changes below check the sidebar and the reader only.
        func live(dark: Bool, _ step: String) async throws {
            try await Task.sleep(for: .seconds(1.5))
            let now = try picture(window), paper = now.background(reader)
            #expect(dark ? paper < 0.1 : paper > 0.7, "\(step): reader \(paper)")
            #expect(now.contrast(reader) >= 4.5, "\(step): reader text \(now.contrast(reader))")
            #expect(now.contrast(sidebar) >= 4.5, "\(step): sidebar text \(now.contrast(sidebar))")
        }
        NSApp.appearance = NSAppearance(named: .darkAqua)
        try await live(dark: true, "System follows the Mac while Wire is open")
        settings.appearance = .light
        try await live(dark: false, "a chosen appearance wins over the Mac")
        NSApp.appearance = NSAppearance(named: .aqua)
        settings.appearance = .dark
        try await live(dark: true, "chosen dark")
        settings.appearance = .system
        try await live(dark: false, "back to System")

        // The settings note promises this: under Unread, a marked story stays until another is selected.
        settings.markOnSelection = true
        defer { settings.markOnSelection = false }
        engine.articles = try engine.stories.ingest(["second", "third"].map { id in
            Article(id: id, desk: .world, title: "The \(id) report from the river", url: "https://example.org/" + id, source: "Fixture Gazette",
                    published: Date(), summary: "A \(id) summary.", tweet: "", tweetChars: 0, hashtags: [], extra: [:])
        })
        model.filters.unread = true
        try await until("two unread stories are listed") { model.items.count == 2 && model.items.allSatisfy(\.unread) && !model.loading }
        let marked = try #require(model.items.first?.id)
        model.select(marked)
        try await until("the selected story was marked read") { model.items.first { $0.id == marked }?.unread == false && !model.loading }
        #expect(model.items.count == 2)

        // ⌥⌘I is a menu command. The earlier shortcut lives in the window.
        let key = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [.command, .control],
            timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber, context: nil,
            characters: "\t", charactersIgnoringModifiers: "i", isARepeat: false, keyCode: 34))
        #expect(window.performKeyEquivalent(with: key), "⌃⌘I is still handled")
    }
}
#endif
