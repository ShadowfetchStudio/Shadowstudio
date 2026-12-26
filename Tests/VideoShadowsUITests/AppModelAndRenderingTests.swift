import AppKit
import StudioTestSupport
import SwiftUI
import Testing
@testable import VideoShadowsCore
@testable import VideoShadowsUI

@MainActor
@Suite("App model")
struct AppModelTests {
    @Test func importAppearanceFollowsItsOwnSetting() {
        let model = AppModel(engine: nil)
        let application = NSApp?.appearance?.name
        for stored in ["dark", "light", "system", "invalid"] {
            model.theme = stored
            #expect(model.appearance.code == (stored == "invalid" ? "system" : stored))
            #expect(NSApp?.appearance?.name == application)
        }
    }

    @Test func discoveryInspectorDistinguishesEmptyFailedAndFilteredResults() {
        let model = AppModel(engine: nil)
        let inspector = InspectorView(model: model)
        #expect(inspector.discoveryHint.contains("Inspect"))
        model.handle(EngineEvent(name: "task.event", task: "t1", data: ["type": "discovery_error", "url": "https://bad", "message": "Nope"]))
        #expect(inspector.discoveryHint.contains("couldn’t be read"))
        model.handle(EngineEvent(name: "task.event", task: "t1", data: ["type": "candidate", "candidate": ["ref": "c9", "title": "Clip", "url": "https://e.org/v"]]))
        model.searchText = "missing"
        #expect(model.filteredCandidates.isEmpty)
        #expect(inspector.discoveryHint.contains("Clear the search"))
        model.searchText = " clip "
        #expect(model.filteredCandidates.map(\.ref) == ["c9"])
    }

    @Test func taskEventsDriveCandidatesProgressAndStatus() {
        let model = AppModel(engine: nil)
        model.handle(EngineEvent(name: "task.started", task: "t1", data: ["kind": "inspect"]))
        #expect(model.activities["t1"]?.title == "Inspecting")
        model.handle(EngineEvent(name: "task.event", task: "t1", data: ["type": "candidate", "candidate": ["ref": "c9", "title": "Clip", "url": "https://e.org/v"]]))
        model.handle(EngineEvent(name: "task.event", task: "t1", data: ["type": "candidate", "candidate": ["ref": "c10", "title": "Dup", "url": "https://e.org/v"]]))
        #expect(model.candidates.map(\.ref) == ["c9"])
        #expect(model.checkedCandidates == ["c9"])
        model.handle(EngineEvent(name: "task.event", task: "t1", data: ["type": "progress", "job_id": "j1", "percent": 42, "speed": 1000, "eta": 7]))
        #expect(model.progress["j1"]?.fraction == 0.42)
        #expect(model.activities["t1"]?.fraction == 0.42)
        model.handle(EngineEvent(name: "task.event", task: "t1", data: ["type": "discovery_error", "url": "https://bad", "message": "Nope"]))
        #expect(model.discoveryErrors.count == 1)
        model.handle(EngineEvent(name: "task.finished", task: "t1", data: ["kind": "inspect", "status": "completed"]))
        #expect(model.activities.isEmpty)
    }

    /// Regression: a row selected in Queue stayed selected after switching to Library, so the
    /// inspector said "2 Items Selected" with one visible row and commands acted on hidden items.
    @Test func changingSectionClearsTheRowSelection() {
        let model = Fixtures.model(selection: .queue)
        model.selectedJobs = Set(model.jobs.prefix(1).map(\.id))
        #expect(!model.selectedJobs.isEmpty)
        model.selection = .queue
        #expect(!model.selectedJobs.isEmpty, "re-selecting the same section keeps the selection")
        model.selection = .library
        #expect(model.selectedJobs.isEmpty)
    }

    @Test func engineRestartClearsRunningState() {
        let model = Fixtures.model()
        #expect(model.isQueueRunning)
        model.handle(.state(.restarting(attempt: 1, after: 0.5)))
        #expect(!model.isQueueRunning)
        #expect(model.progress.isEmpty)
        #expect(model.notices.last?.kind == .warning)
    }

    @Test func filtersAndSidebarGroups() {
        let model = Fixtures.model()
        #expect(model.projects == ["Civic Archive", "Coastal Survey"])
        #expect(model.tags.contains("harbor"))
        #expect(model.libraryJobs.count == 3)
        #expect(model.clipJobs.count == 1)
        model.queueFilter = .failed
        #expect(model.queueJobs.map(\.id) == ["a4"])
        model.queueFilter = .active
        model.searchText = "ferry"
        #expect(model.queueJobs.map(\.id) == ["a2"])
        #expect(model.jobs(for: .project("Coastal Survey")).isEmpty)  // search still applies
        model.searchText = ""
        #expect(model.jobs(for: .project("Coastal Survey")).count == 3)
        #expect(model.activeCount == 3)
    }

    @Test func toolbarOnlyReplacesDraftOnceThereIsAValidAddress() {
        let model = AppModel(engine: nil)
        let draft = "https://a.example/1\nhttps://b.example/2"
        model.urlText = draft
        for bad in ["pasted by mistake", "https://", "https://missing host/a", "   "] {
            model.toolbarURL = bad
            #expect(!model.prepareToolbarInspection())
            #expect(model.urlText == draft)
            #expect(model.toolbarURL == bad)
        }
        model.toolbarURL = "  https://studio.example/video?a=1&b=2 "
        #expect(model.prepareToolbarInspection())
        #expect(model.urlsInField == ["https://studio.example/video?a=1&b=2"])
        #expect(model.toolbarURL.isEmpty)
        #expect(model.selection == .discover)
    }

    @Test func addingURLsKeepsOnlyWebAddressesAndDeduplicates() {
        let model = AppModel(engine: nil)
        model.addURLs(from: "https://a.example/1\nnot a url\nhttps://a.example/1\nhttp://b.example/2")
        #expect(model.urlsInField == ["https://a.example/1", "http://b.example/2"])
        model.addURLs(from: "https://c.example/3")
        #expect(model.urlsInField.count == 3)
    }

    @Test func sidebarSelectionRoundTrips() {
        for item in SidebarItem.fixed + [.project("Civic Archive"), .tag("harbor")] {
            #expect(ContentView.decode(ContentView.encode(item)) == item)
        }
        #expect(ContentView.decode("garbage") == .discover)
    }
}

/// Renders the main views offscreen in light and dark and writes PNGs when
/// VIDEOSHADOWS_SCREENSHOT_DIR is set.
@MainActor
@Suite("Rendering and accessibility", .serialized)
struct RenderingTests {
    static let outputDir = ProcessInfo.processInfo.environment["VIDEOSHADOWS_SCREENSHOT_DIR"].map(URL.init(fileURLWithPath:))

    func host<V: View>(_ view: V, size: CGSize, dark: Bool) -> (NSWindow, NSView) {
        _ = NSApplication.shared
        let hosting = NSHostingView(rootView: view.frame(width: size.width, height: size.height))
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        window.contentView = hosting
        hosting.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        hosting.layoutSubtreeIfNeeded()
        return (window, hosting)
    }

    func snapshot(_ view: NSView) -> NSBitmapImageRep? {
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return nil }
        view.cacheDisplay(in: view.bounds, to: rep)
        return rep
    }

    func save(_ rep: NSBitmapImageRep, _ name: String) throws {
        guard let dir = Self.outputDir else { return }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try rep.representation(using: .png, properties: [:])?.write(to: dir.appendingPathComponent(name + ".png"))
    }

    /// Distinct colours in a coarse sample: a blank render has one or two.
    func colourVariety(_ rep: NSBitmapImageRep) -> Int {
        var colours = Set<String>()
        for x in stride(from: 0, to: rep.pixelsWide, by: max(1, rep.pixelsWide / 40)) {
            for y in stride(from: 0, to: rep.pixelsHigh, by: max(1, rep.pixelsHigh / 40)) {
                if let c = rep.colorAt(x: x, y: y) { colours.insert(String(format: "%.1f%.1f%.1f", c.redComponent, c.greenComponent, c.blueComponent)) }
            }
        }
        return colours.count
    }

    struct Case {
        var name: String
        var selection: SidebarItem
    }

    static let cases = [Case(name: "discover", selection: .discover), Case(name: "queue", selection: .queue),
                        Case(name: "library", selection: .library), Case(name: "clips", selection: .clips)]

    @Test(arguments: [false, true])
    func mainViewsRender(dark: Bool) throws {
        for item in Self.cases {
            let model = Fixtures.model(selection: item.selection)
            model.selectedJobs = item.selection == .library ? ["b1"] : item.selection == .queue ? ["a1"] : []
            model.focusedCandidate = item.selection == .discover ? "c1" : nil
            let view = NavigationSplitView {
                SidebarView(model: model)
            } detail: {
                detail(model, item.selection)
                    .safeAreaInset(edge: .bottom, spacing: 0) { ActivityBar(model: model) }
            }
            .inspector(isPresented: .constant(true)) { InspectorView(model: model) }
            let (window, hosted) = host(view, size: CGSize(width: 1180, height: 700), dark: dark)
            let rep = try #require(snapshot(hosted))
            #expect(colourVariety(rep) > 3, "\(item.name) rendered blank")
            try save(rep, "\(item.name)-\(dark ? "dark" : "light")")
            window.close()
        }
    }

    @ViewBuilder func detail(_ model: AppModel, _ item: SidebarItem) -> some View {
        switch item {
        case .discover: DiscoverView(model: model)
        case .queue: QueueView(model: model)
        default: LibraryView(model: model, item: item)
        }
    }

    @Test(arguments: [false, true])
    func settingsRender(dark: Bool) throws {
        let model = Fixtures.model()
        for (name, view) in [("settings-downloads", AnyView(DownloadSettings(model: model))), ("settings-tools", AnyView(ToolsSettings(model: model)))] {
            let (window, hosted) = host(view, size: CGSize(width: 560, height: 640), dark: dark)
            let rep = try #require(snapshot(hosted))
            #expect(colourVariety(rep) > 4)
            try save(rep, "\(name)-\(dark ? "dark" : "light")")
            window.close()
        }
    }

    /// macOS stops an app whose window needs more layout passes than it has views. The whole page, with its toolbar and
    /// columns, must settle well before that in the smallest window, also while the inspector opens and closes.
    @Test(.enabled(if: AppDesign.isDrawn, Comment(rawValue: AppDesign.elsewhere)), arguments: [true, false])
    func theWholePageSettlesInTheSmallestWindow(inspector: Bool) throws {
        final class Counting: NSWindow {
            var passes = 0, most = 0
            override func updateConstraintsIfNeeded() {
                passes += 1
                most = max(most, passes)
                super.updateConstraintsIfNeeded()
            }
        }
        _ = NSApplication.shared
        let model = Fixtures.model()
        model.showInspector = inspector
        let window = Counting(contentRect: CGRect(origin: .zero, size: ImportInStudio.smallest), styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let hosting = NSHostingView(rootView: ImportInStudio(model: model))
        window.contentView = hosting
        func turns(_ count: Int) {
            for _ in 0..<count {
                window.passes = 0
                RunLoop.main.run(until: Date().addingTimeInterval(0.02))
            }
        }
        func views(_ view: NSView) -> Int { view.subviews.reduce(1) { $0 + views($1) } }
        turns(40)
        for _ in 0..<4 {
            model.showInspector.toggle()
            turns(20)
        }
        let limit = views(hosting.superview ?? hosting)
        print("LAYOUT inspector \(inspector): most passes \(window.most), views \(limit)")
        #expect(window.most > 0 && window.most < limit / 2, "\(window.most) passes for \(limit) views")
    }

    /// The screens for a damaged library, restoring, erasing and the support report.
    @Test(arguments: [false, true])
    func recoveryAndPrivacyScreensRender(dark: Bool) async throws {
        /// The window draws its own background, which a view capture leaves out.
        func saveOnWindow(_ rep: NSBitmapImageRep, _ name: String) throws {
            NSGraphicsContext.saveGraphicsState()
            defer { NSGraphicsContext.restoreGraphicsState() }
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
            NSAppearance(named: dark ? .darkAqua : .aqua)?.performAsCurrentDrawingAppearance {
                NSColor.windowBackgroundColor.set()
                NSRect(origin: .zero, size: rep.size).fill(using: .destinationOver)
            }
            try save(rep, "import-\(name)-\(dark ? "dark" : "light")")
        }
        func write(_ view: some View, _ name: String, _ width: CGFloat, _ height: CGFloat) throws {
            let (window, hosted) = host(view, size: CGSize(width: width, height: height), dark: dark)
            defer { window.close() }
            let rep = try #require(snapshot(hosted))
            #expect(colourVariety(rep) > 2, "\(name) rendered blank")
            try saveOnWindow(rep, name)
        }
        /// A confirmation is a sheet, so it is drawn from its own window, far off every display.
        func writeDialog(_ view: some View, _ name: String, size: CGSize = CGSize(width: 700, height: 420)) throws {
            let (window, _) = host(view, size: size, dark: dark)
            window.setFrameOrigin(CGPoint(x: -20_000, y: -20_000))
            defer {
                if let sheet = window.attachedSheet { window.endSheet(sheet) }
                window.close()
            }
            let end = Date().addingTimeInterval(5)
            while window.attachedSheet == nil, Date() < end { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
            let sheet = try #require(window.attachedSheet, "\(name) was not shown")
            RunLoop.main.run(until: Date().addingTimeInterval(0.4))
            let rep = try #require(sheet.contentView.flatMap(snapshot))
            try saveOnWindow(rep, name)
        }
        let home = try LibraryRestoreTests.Home()
        defer { try? FileManager.default.removeItem(at: home.root) }
        try Data(repeating: 0x41, count: 9000).write(to: home.live)
        let model = AppModel(engine: home.client())
        await model.start()
        #expect(await LibraryRestoreTests().settle { model.canStartEmpty })
        #expect(ActivityBar(model: model).engineHealth == .problem("Library unavailable"))
        for (name, width) in [("damaged", 1000.0), ("damaged-narrow", 520.0)] {
            try write(DiscoverView(model: model).safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 0) {
                    LibraryProblemBar(model: model, problem: model.libraryProblem ?? "")
                    Divider()
                    ActivityBar(model: model)
                }
            }, name, width, 480)
        }
        #expect(LibraryProblemBar.emptyMessage(folder: NSHomeDirectory() + "/Import").contains("in ~/Import."))
        try writeDialog(LibraryProblemBar(model: model, problem: "", confirmEmpty: true), "confirm-empty")
        try writeDialog(RestoreBackupButton(model: model, source: URL(fileURLWithPath: "/Users/Shared/Import Backup.sqlite3")), "confirm-restore")
        await model.shutdown()
        let empty = AppModel(engine: nil)
        try write(QueueView(model: empty), "empty-queue", 700, 320)
        try write(LibraryView(model: empty, item: .library), "empty-library", 700, 320)

        let sample = AppModel(engine: nil)
        sample.loadFixture(jobs: Fixtures.jobs.map { var job = $0; job.removed = job.status == .completed; return job })
        sample.confirmErase = true
        // Import's whole page, which only the app's design draws (see ImportLayoutTests).
        if AppDesign.isDrawn {
            try writeDialog(ImportInStudio(model: sample), "confirm-erase", size: ImportInStudio.smallest)
        }
        sample.confirmErase = false
        let report = SupportReport(request: [:], text: """
            {
              "engine_version": "3.0.0",
              "diagnostics": {
                "tools": { "ffmpeg": "8.0", "ffprobe": "8.0" }
              },
              "activity": [
                "2026-12-22T09:30:00Z [info] Inspecting https://media.example",
                "2026-12-22T09:30:04Z [error] Cookie=[redacted]"
              ]
            }
            """)
        try write(SupportReportSheet(model: sample, report: report), "report", 560, 420)
        try write(AdvancedSettings(model: sample), "advanced-settings", 560, 640)

        let paused = AppModel(engine: nil)
        paused.loadFixture(jobs: Fixtures.jobs.filter { $0.status == .queued }, paused: true)
        try write(QueueView(model: paused).safeAreaInset(edge: .bottom, spacing: 0) { ActivityBar(model: paused) }, "paused-queue", 900, 360)
        try write(ScheduleSheet(model: paused, jobs: paused.jobs, later: true), "schedule", 480, 420)
        try write(BackgroundSettings(model: paused), "background-settings", 560, 520)
    }

    /// Strongest contrast between any pixel and the background of a drawing that holds only text.
    func textContrast(_ view: some View, dark: Bool) throws -> Double {
        let (window, hosted) = host(view.frame(maxWidth: .infinity, maxHeight: .infinity).background(dark ? Color.black : Color.white), size: CGSize(width: 420, height: 260), dark: dark)
        defer { window.close() }
        let rep = try #require(snapshot(hosted))
        func linear(_ c: Double) -> Double { c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        var strongest = 1.0
        for y in 0..<rep.pixelsHigh {
            for x in 0..<rep.pixelsWide {
                guard let c = rep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) else { continue }
                let l = 0.2126 * linear(c.redComponent) + 0.7152 * linear(c.greenComponent) + 0.0722 * linear(c.blueComponent)
                strongest = max(strongest, dark ? (l + 0.05) / 0.05 : 1.05 / (l + 0.05))
            }
        }
        return strongest
    }

    @Test(arguments: [false, true])
    func emptyPageWordsAreReadable(dark: Bool) throws {
        let title = ContentUnavailableView { Text("Nothing Here Yet") }
        let words = ContentUnavailableView { Text(verbatim: "") } description: { Text("Finished downloads appear here with their details.") }
        let (titleContrast, wordsContrast) = (try textContrast(title.emptyPageInk(), dark: dark), try textContrast(words.emptyPageInk(), dark: dark))
        #expect(titleContrast >= 4.5, "title \(titleContrast)")
        #expect(wordsContrast >= 4.5, "description \(wordsContrast)")
        // Guards the measurement: without the ink, the light page is below the limit.
        if !dark { #expect(try textContrast(words, dark: dark) < 4.5) }
    }

    /// UX-S9: a green "running" dot stood beside "Library unavailable".
    @Test func theEngineSymbolFollowsALibraryProblem() {
        // recoveryAndPrivacyScreensRender checks this with a damaged library.
        let model = Fixtures.model()
        #expect(ActivityBar(model: model).engineHealth == .running)
        model.handle(.state(.failed("stopped")))
        #expect(ActivityBar(model: model).engineHealth == .problem("Engine unavailable"))
    }

    @Test func statusIsNotColourOnly() {
        for status in JobStatus.allCases {
            #expect(!status.label.isEmpty && !status.symbol.isEmpty)
        }
        #expect(Set(JobStatus.allCases.map(\.symbol)).count == JobStatus.allCases.count)
    }
}
