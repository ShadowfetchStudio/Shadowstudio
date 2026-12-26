import AppKit
import AVKit
import SwiftUI
import StudioTestSupport
import Testing
@testable import ClipShadows

/// Editing controls, feedback and accessibility of the main window.
@Suite(.serialized, .hangGuard)
struct InterfaceTests {
    @Test @MainActor func mediaHelpFollowsTheDoubleClickAction() {
        let missing = MediaRow.activationHelp(offline: true)
        #expect(missing.contains("relink"))
        #expect(!missing.contains("append"))
        #expect(MediaRow.activationHelp(offline: false).contains("append"))
    }

    @Test func editorHonorsContrastDifferentiationAndReducedMotionTogether() {
        for contrast in [ColorSchemeContrast.standard, .increased] {
            for differentiate in [false, true] {
                for reduced in [false, true] {
                    let style = EditorDisplay().respecting(contrast: contrast, differentiate: differentiate, reduceMotion: reduced)
                    #expect(style.emphasizeSelection == (differentiate || contrast == .increased))
                    #expect((style.bannerAnimation == nil) == reduced)
                    let stronger = EditorDisplay(emphasizeSelection: true, reduceMotion: true)
                    #expect(stronger.respecting(contrast: contrast, differentiate: differentiate, reduceMotion: reduced) == stronger)
                }
            }
        }
    }

    @Test func shuttleSpeedsDoubleAndReverse() {
        var rate = 0.0
        var forward: [Double] = []
        for _ in 0..<5 { rate = EditorStore.shuttle(from: rate, forward: true); forward.append(rate) }
        #expect(forward == [1, 2, 4, 8, 8])
        #expect(EditorStore.shuttle(from: 4, forward: false) == -1)
        #expect(EditorStore.shuttle(from: -1, forward: false) == -2)
        #expect(EditorStore.shuttle(from: -8, forward: false) == -8)
        #expect(EditorStore.shuttle(from: -2, forward: true) == 1)
    }

    @Test @MainActor func jklDriveTheStoreAndKStops() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        editor.edit("Setup") { $0 = Fixture.project() }
        editor.seek(to: 0)
        editor.shuttle(forward: false)
        #expect(!editor.isPlaying && editor.shuttleRate == 0, "nothing plays backward from the start")
        editor.seek(to: 4)
        editor.shuttle(forward: true)
        editor.shuttle(forward: true)
        #expect(editor.isPlaying && editor.shuttleRate == 2)
        editor.shuttle(forward: false)
        #expect(editor.shuttleRate == -1)
        editor.pause()
        #expect(!editor.isPlaying && editor.shuttleRate == 0)
        editor.togglePlay()
        #expect(editor.isPlaying && editor.shuttleRate == 1)
        editor.stepFrame(delta: 1)
        #expect(!editor.isPlaying && abs(editor.playhead - (4 + 1.0 / 30)) < 1e-9)
    }

    @Test func exportTimeRemainingIsPlain() {
        #expect(EditorStore.remainingText(progress: 0.02, elapsed: 10) == nil)
        #expect(EditorStore.remainingText(progress: 0.5, elapsed: 0.5) == nil)
        #expect(EditorStore.remainingText(progress: 0.9, elapsed: 9) == "Almost done")
        let seconds = EditorStore.remainingText(progress: 0.5, elapsed: 21)
        #expect(seconds?.hasPrefix("About 20 sec") == true, "\(seconds ?? "nil")")
        let minutes = EditorStore.remainingText(progress: 0.25, elapsed: 100)
        #expect(minutes?.hasPrefix("About 5 min") == true, "\(minutes ?? "nil")")
    }

    @Test @MainActor func problemsOfferTheNextStepOnlyWhileTheyApply() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        editor.edit("Setup") { $0 = Fixture.project() }
        editor.errorBanner = "Export failed."
        editor.errorRecovery = .exportAgain
        editor.errorBanner = "Another problem."
        #expect(editor.errorRecovery == nil)
        editor.errorBanner = "Export failed."
        editor.errorRecovery = .exportAgain
        editor.recover(.exportAgain)
        #expect(editor.errorBanner == nil && editor.sheet == .export)
    }

    @Test @MainActor func deniedPermissionOffersTheSettingsPane() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        editor.beginTool("Transcribing…") {
            throw EditorError("Shadow Studio needs permission to recognize speech.", recovery: .openSpeechSettings)
        }
        await editor.toolTask?.value
        #expect(editor.errorBanner == "Shadow Studio needs permission to recognize speech.")
        #expect(editor.errorRecovery == .openSpeechSettings)
        #expect(ErrorRecovery.openSpeechSettings.title == "Open Privacy Settings")
    }

    // MARK: Accessibility and rendering

    @MainActor private func host<V: View>(_ view: V, size: CGSize, dark: Bool = false) -> (NSWindow, NSView) {
        let window = NSWindow(contentRect: CGRect(origin: CGPoint(x: 40, y: 40), size: size),
                              styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        window.isReleasedWhenClosed = false
        window.alphaValue = 0
        window.ignoresMouseEvents = true
        let hosting = NSHostingView(rootView: view)
        window.contentView = hosting
        window.orderFrontRegardless()
        hosting.layoutSubtreeIfNeeded()
        return (window, hosting)
    }

    /// Spin the main run loop so SwiftUI and AppKit finish layout, as the app's event loop would.
    @MainActor private func spin(_ seconds: Double) {
        RunLoop.main.run(until: .now.addingTimeInterval(seconds))
    }

    @MainActor private func settle(_ seconds: Double = 0.4) async {
        let end = Date.now.addingTimeInterval(seconds)
        while Date.now < end {
            spin(0.02)
            await Task.yield()
        }
    }

    /// Waits for something that has no fixed duration, at most ten seconds. Check it again afterwards.
    @MainActor private func settle(until done: () -> Bool) async {
        let end = Date.now.addingTimeInterval(10)
        while !done(), Date.now < end { await settle(0.02) }
    }

    /// Icon-only buttons must carry a spoken name. IconButton always sets one from its title,
    /// so check every other button whose label is just a symbol, and every IconButton title.
    @Test func iconOnlyControlsHaveAccessibleNames() throws {
        let sources = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: "Sources/ClipShadows")
        let files = try FileManager.default.contentsOfDirectory(at: sources, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "swift" }
        #expect(files.count > 20)
        let iconOnly = try Regex(#"label:\s*\{\s*Image\(systemName:[^}]*\}"#)
        let iconButton = try Regex(#"IconButton\(\s*("[^"]*"|[^,]+),"#)
        var checked = 0
        for file in files {
            let text = try String(contentsOf: file, encoding: .utf8)
            for match in text.matches(of: iconOnly) {
                let after = text[match.range.upperBound...].prefix(260)
                #expect(after.contains(".accessibilityLabel(") || after.contains(".help("),
                        "\(file.lastPathComponent): icon-only button without a name near \(text[match.range].prefix(60))")
                checked += 1
            }
            for match in text.matches(of: iconButton) {
                let title = String(text[match.range]).dropFirst("IconButton(".count).dropLast()
                #expect(title != "\"\"", "\(file.lastPathComponent): empty IconButton title")
                checked += 1
            }
        }
        #expect(checked >= 25, "checked \(checked)")
    }

    /// A misspelled or unavailable symbol renders as nothing, leaving an empty control.
    @Test func everySymbolNameExists() throws {
        let sources = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: "Sources/ClipShadows")
        let literal = try Regex(#"(?:systemImage|systemName): "([a-z0-9.]+)"|IconButton\([^,\n]+, "([a-z0-9.]+)""#)
        var names = Set<String>()
        for file in try FileManager.default.contentsOfDirectory(at: sources, includingPropertiesForKeys: nil)
        where file.pathExtension == "swift" {
            let text = try String(contentsOf: file, encoding: .utf8)
            for match in text.matches(of: literal) {
                for index in 1..<match.output.count {
                    if let name = match.output[index].substring { names.insert(String(name)) }
                }
            }
        }
        #expect(names.count > 30)
        for name in names.sorted() {
            #expect(NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil, "missing symbol \(name)")
        }
    }

    @Test func clipsAnnounceStateThatColorShows() {
        var clip = Fixture.project(count: 1).clips[0]
        let clock = { (t: Double) in TimecodeFormatter.format(t, fps: 30) }
        #expect(clip.accessibilityDescription(clock: clock) == "Video, Sample, 00:00:00:00, 5.0 s")
        clip.speed = 2
        clip.muted = true
        clip.endTransform = ClipTransform(scale: 2)
        let spoken = clip.accessibilityDescription(clock: clock)
        #expect(spoken.hasSuffix("2.5 s, 2× speed, muted, animated"), "\(spoken)")
    }

    @Test @MainActor func momentSearchKeyboardCommit() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        var project = Fixture.project()
        // Before typing, the list has three results, so "1 of 2" can only be the finished search.
        project.markers = [TimelineMarker(time: 8, name: "Stop")]
        editor.makeProject(project)
        let (window, view) = host(WorkspaceSheet(choice: .moments).environmentObject(editor),
                                  size: CGSize(width: 600, height: 454))
        defer { window.close() }
        func field(_ view: NSView) -> NSSearchField? {
            if let search = view as? NSSearchField { return search }
            for child in view.subviews {
                if let found = field(child) { return found }
            }
            return nil
        }
        await settle()
        let search = try #require(field(view))
        let input = try #require(search.currentEditor() as? NSTextView)
        await settle(until: { search.accessibilityHelp()?.contains("1 of 3") == true })
        #expect(search.accessibilityHelp()?.contains("1 of 3") == true)
        search.stringValue = "sample"
        NotificationCenter.default.post(name: NSControl.textDidChangeNotification, object: search)
        // The index and the search run in the background: arrows act on results, so wait until they show.
        await settle(until: { search.accessibilityHelp()?.contains("1 of 2") == true })
        #expect(search.accessibilityHelp()?.contains("1 of 2") == true)
        input.doCommand(by: #selector(NSResponder.moveDown(_:)))
        await settle(until: { search.accessibilityHelp()?.contains("2 of 2") == true })
        #expect(editor.playhead == 0)
        #expect(search.accessibilityHelp()?.contains("2 of 2") == true)
        #expect(search.accessibilityHelp()?.contains("00:00:05:00") == true)
        input.doCommand(by: #selector(NSResponder.insertNewline(_:)))
        await settle(until: { editor.playhead == 5 })
        #expect(editor.playhead == 5)
    }

    /// Reopening Find in Timeline shows the last query for this project, selected so that typing
    /// replaces it. Another project starts empty.
    @Test @MainActor func momentSearchRemembersTheSelectedLastQuery() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        editor.makeProject(Fixture.project())
        let first = editor.project.id
        func field(_ view: NSView) -> NSSearchField? {
            if let search = view as? NSSearchField { return search }
            for child in view.subviews {
                if let found = field(child) { return found }
            }
            return nil
        }
        func open() async throws -> (NSWindow, NSSearchField, NSTextView) {
            let (window, view) = host(WorkspaceSheet(choice: .moments).environmentObject(editor),
                                      size: CGSize(width: 600, height: 454))
            await settle()
            let search = try #require(field(view))
            let input = try #require(search.currentEditor() as? NSTextView)
            return (window, search, input)
        }
        var (window, search, input) = try await open()
        #expect(search.stringValue.isEmpty)
        input.insertText("sample take", replacementRange: input.selectedRange())
        await settle(0.15)
        #expect(editor.momentQuery(for: first) == "sample take")
        window.close()

        (window, search, input) = try await open()
        #expect(search.stringValue == "sample take")
        #expect(input.selectedRange() == NSRange(location: 0, length: 11), "the whole query is selected")
        input.insertText("s", replacementRange: input.selectedRange())
        await settle(0.15)
        #expect(search.stringValue == "s", "typing replaces the remembered query")
        #expect(editor.momentQuery(for: first) == "s")
        window.close()

        editor.makeProject(Fixture.project())
        (window, search, _) = try await open()
        #expect(search.stringValue.isEmpty, "each project keeps its own query")
        window.close()
        #expect(editor.momentQuery(for: first) == "s")
    }

    @Test @MainActor func recoverUsingProjectSearchAndReturn() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        editor.makeProject(Fixture.project())
        let library = try #require(editor.library)
        var previous = Fixture.project()
        previous.name = "High tide"
        let saved = try library.create(previous)
        previous.name = "New tide"
        _ = try library.save(previous, replacing: saved)
        try FileManager.default.removeItem(at: saved.url)
        let (window, view) = host(WorkspaceSheet(choice: .projects).environmentObject(editor),
                                  size: CGSize(width: 540, height: 440))
        defer { window.close() }
        await settle()
        func find(_ view: NSView) -> NSSearchField? {
            if let field = view as? NSSearchField { return field }
            return view.subviews.lazy.compactMap { find($0) }.first
        }
        let field = try #require(find(view))
        let input = try #require(field.currentEditor() as? NSTextView)
        field.stringValue = "high tide"
        NotificationCenter.default.post(name: NSControl.textDidChangeNotification, object: field)
        await settle(0.2)
        #expect(field.accessibilityHelp()?.contains("Recover Copy") == true)
        input.doCommand(by: #selector(NSResponder.insertNewline(_:)))
        await settle(0.15)
        #expect(editor.project.name == "High tide Recovered")
        #expect(editor.project.id != previous.id)
    }

    @Test @MainActor func findSurvivesAHiddenSidebarAndNoMatches() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        editor.edit("Setup") { $0 = Fixture.project() }
        let (window, view) = host(ClipShadowsRootView().environmentObject(editor),
                                  size: CGSize(width: 1040, height: 620))
        defer { window.close() }
        func descendant<T: NSView>(_ type: T.Type, in root: NSView) -> T? {
            if let found = root as? T { return found }
            for child in root.subviews {
                if let found = descendant(type, in: child) { return found }
            }
            return nil
        }
        await settle()
        editor.showLibrary = false
        await settle(0.15)
        editor.showLibrary = true
        editor.findRequest = true
        await settle()
        let search = try #require(descendant(NSSearchField.self, in: view))
        #expect(search.currentEditor() != nil)
        // Project Media now renders a scrolling grid. Count the scroll region
        // disappearing and returning while preserving the same focused field.
        func scrollRegions(_ root: NSView) -> Int {
            root.subviews.reduce(root is NSScrollView ? 1 : 0) { $0 + scrollRegions($1) }
        }
        let populated = scrollRegions(view)
        #expect(populated > 0)
        search.stringValue = "unknown-cut"
        NotificationCenter.default.post(name: NSControl.textDidChangeNotification, object: search)
        await settle(0.2)
        #expect(descendant(NSSearchField.self, in: view) === search)
        #expect(search.stringValue == "unknown-cut")
        #expect(scrollRegions(view) < populated)
        search.stringValue = ""
        NotificationCenter.default.post(name: NSControl.textDidChangeNotification, object: search)
        await settle(0.2)
        #expect(scrollRegions(view) == populated)
        #expect(editor.fitZoom * max(1, editor.project.totalDuration) >= 850)
        let before = editor.project
        editor.seek(to: 4)
        editor.setZoom(180)
        editor.showTimeline = false
        await settle(0.2)
        editor.showTimeline = true
        await settle(0.2)
        #expect(editor.timelineZoom == 180)
        #expect(editor.project == before)
        #expect(editor.playhead == 4)
        editor.seek(to: 0)
        editor.showTimeline = false
        await settle(0.2)
        editor.showTimeline = true
        await settle(0.2)
        #expect(editor.timelineZoom == 180, "Panel visibility must preserve manual zoom at frame zero")
    }

    @MainActor private func timeline(in view: NSView, length: Double) -> NSScrollView? {
        if let scroll = view as? NSScrollView,
           let document = scroll.documentView, document.frame.width >= length {
            return scroll
        }
        for child in view.subviews {
            if let scroll = timeline(in: child, length: length) { return scroll }
        }
        return nil
    }

    /// Both the clock and the visible rect can be right while a centered
    /// overlay puts the actual needle half a document away from its frame.
    @Test @MainActor func paintedPlayheadMatchesTheRulerAfterZoomAndScroll() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        let project = Fixture.project(count: 18)
        editor.makeProject(project)
        let (window, view) = host(MultiTrackTimelineView().environmentObject(editor),
                                  size: CGSize(width: 1024, height: 300))
        defer { window.close() }
        await settle()
        // AppKit can constrain the initial window to the screen (1024 pt on
        // the hosted Mac). A resize in Fit changes the ruler scale. Measure
        // both fitted widths, then check that manual zoom stays fixed.
        let cases: [(CGFloat, Double?, Double)] = [
            (1024, nil, 12), (1040, nil, 12), (1210, 48, 2), (1210, 48, 71)
        ]
        for (width, manualZoom, time) in cases {
            window.setContentSize(CGSize(width: width, height: 300))
            if let manualZoom { editor.setZoom(manualZoom) }
            editor.seek(to: time)
            await settle(0.2)
            view.layoutSubtreeIfNeeded()
            let scroll = try #require(timeline(in: view, length: project.totalDuration * editor.timelineZoom))
            let zoom = manualZoom ?? (scroll.contentView.bounds.width - 46) / project.totalDuration
            #expect(abs(editor.timelineZoom - zoom) < 0.0001)
            let clip = scroll.contentView
            let rect = view.convert(clip.bounds, from: clip).integral
            let bitmap = try #require(view.bitmapImageRepForCachingDisplay(in: rect))
            view.cacheDisplay(in: rect, to: bitmap)
            // Only the red needle crosses both lanes in the synthetic sample.
            let columns = (0..<bitmap.pixelsWide).filter { x in
                [4, 7].allSatisfy { row in
                    guard let c = bitmap.colorAt(x: x, y: bitmap.pixelsHigh * row / 10)?.usingColorSpace(.sRGB)
                    else { return false }
                    return c.redComponent > 0.75 && c.greenComponent < 0.6 && c.blueComponent < 0.6
                }
            }
            let middle = try #require(columns.dropFirst(columns.count / 2).first, "Missing needle at \(time)s")
            let x = Double(middle) * rect.width / Double(bitmap.pixelsWide)
            let expected = time * zoom - scroll.documentVisibleRect.minX
            #expect(abs(x - expected) <= 2, "Needle at \(x), expected \(expected) for \(time)s")
        }
    }

    /// A later, longer caption can completely cover the
    /// selected one. Check the painted edges inside that longer gold bar.
    @Test(arguments: [0, 140]) @MainActor
    func captionSelectionSurvivesOverlappingCues(_ additional: Int) async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        var project = Fixture.project(count: 18)
        // Keep text away from the three sample columns.
        let selected = CaptionCue(id: UUID(), text: "A", startTime: 30, endTime: 35)
        project.captions = [selected, CaptionCue(id: UUID(), text: "B", startTime: 26, endTime: 38)]
        for i in 0..<additional {
            let time = 40 + Double(i) / 3
            project.captions.append(CaptionCue(id: UUID(), text: "Cut \(i)", startTime: time, endTime: time + 0.3))
        }
        editor.makeProject(project)
        editor.selectCaption(selected.id)
        for dark in [false, true] {
            let display = EditorDisplay(emphasizeSelection: dark)
            let (window, view) = host(MultiTrackTimelineView().environmentObject(editor)
                .environment(\.additionalEditorSupport, display), size: CGSize(width: 1040, height: 300), dark: dark)
            defer { window.close() }
            await settle(0.2)
            let scroll = try #require(timeline(in: view, length: 850))
            let clip = scroll.contentView
            let area = view.convert(clip.bounds, from: clip).integral
            let bitmap = try #require(view.bitmapImageRepForCachingDisplay(in: area))
            view.cacheDisplay(in: area, to: bitmap)
            let y = 26 + (area.height - 26) * 0.39 / 5.45
            let row = Int(y * CGFloat(bitmap.pixelsHigh) / area.height)
            func color(_ time: Double, _ offset: Int = 0) -> NSColor? {
                let x = time * editor.timelineZoom - scroll.documentVisibleRect.minX
                let column = Int(x * CGFloat(bitmap.pixelsWide) / area.width) + offset
                guard (0..<bitmap.pixelsWide).contains(column) else { return nil }
                return bitmap.colorAt(x: column, y: row)?.usingColorSpace(.sRGB)
            }
            let gold = try #require(color(32))
            #expect(gold.redComponent > 0.8 && gold.greenComponent > 0.65 && gold.blueComponent < 0.7)
            for edge in [selected.startTime, selected.endTime] {
                let visible = (-3...3).contains { (color(edge, $0)?.redComponent ?? 1) < 0.5 }
                #expect(visible, "No dark edge at \(edge) seconds, dark appearance \(dark)")
            }
        }
    }

    /// Reusing a row or a button must not leave the previous cue's text
    /// onscreen. Inspect the painted label inside the bar, clear of its edge.
    @Test @MainActor func shortCaptionLabelsRedrawAfterEditAndUndo() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        var project = Fixture.project(count: 40)
        project.captions = [CaptionCue(id: UUID(), text: "MM", startTime: 4, endTime: 9)]
        editor.makeProject(project)
        for dark in [false, true] {
            editor.setZoom(8)
            let (window, view) = host(MultiTrackTimelineView().environmentObject(editor),
                                      size: CGSize(width: 1_040, height: 300), dark: dark)
            defer { window.close() }
            await settle(0.2)
            let scroll = try #require(timeline(in: view, length: 1_500))
            func ink() throws -> Int {
                let clip = scroll.contentView
                let area = view.convert(clip.bounds, from: clip).integral
                let bitmap = try #require(view.bitmapImageRepForCachingDisplay(in: area))
                view.cacheDisplay(in: area, to: bitmap)
                let sx = CGFloat(bitmap.pixelsWide) / area.width
                let sy = CGFloat(bitmap.pixelsHigh) / area.height
                let x = 4 * editor.timelineZoom - scroll.documentVisibleRect.minX
                let y = 26 + (area.height - 26) * 0.39 / 5.45
                try #require(x >= 0 && x + 40 <= area.width && y + 6 < area.height)
                var count = 0
                for row in Int((y - 6) * sy)...Int((y + 6) * sy) {
                    for column in Int((x + 5) * sx)..<Int((x + 35) * sx) {
                        if let color = bitmap.colorAt(x: column, y: row)?.usingColorSpace(.sRGB),
                           color.redComponent < 0.4 { count += 1 }
                    }
                }
                return count
            }
            let initial = try ink()
            #expect(initial > 10)
            editor.edit("Retitle") { $0.captions[0].text = "." }
            await settle(0.15)
            let edited = try ink()
            #expect(edited < initial / 2)
            editor.undoManager.undo()
            await settle(0.15)
            let restored = try ink()
            #expect(restored > initial / 2)
        }
    }

    /// Optional repeatable media workload for the pan and zoom benchmarks.
    /// Exercise real thumbnails and audio peaks independently of AVPlayer.
    @MainActor private func timelineProject(_ count: Int, fixture: Fixture, editor: EditorStore) async throws -> ClipProject {
        var project = Fixture.project(count: count)
        // Repeated footage can share waveform work. Also measure cuts with
        // different source intervals and mixes, keeping their widths fixed.
        if ProcessInfo.processInfo.environment["CS_TIMELINE_MIXED"] == "1" {
            for i in project.clips.indices {
                let start = Double(i * 13 % 41) / 10
                project.clips[i].sourceStart = start
                project.clips[i].sourceEnd = start + 5
                project.clips[i].volume = Double(i * 7 % 13) / 12
                if i.isMultiple(of: 11) {
                    project.clips[i].fadeIn = 1
                    project.clips[i].fadeOut = 0.25
                }
            }
        }
        if ProcessInfo.processInfo.environment["CS_TIMELINE_CAPTIONS"] == "1" {
            project.captions = project.clips.enumerated().map { index, clip in
                CaptionCue(id: UUID(), text: "Caption for the next scene \(index)",
                           startTime: clip.timelineStart + 0.5, endTime: clip.timelineEnd - 0.5,
                           linkedClipID: clip.id)
            }
        }
        if ProcessInfo.processInfo.environment["CS_TIMELINE_MEDIA"] == "1" {
            let url = try await fixture.camera("Source", frames: 300, soundSeconds: 10) { frame in
                CIColor(red: CGFloat(frame % 30) / 30, green: 0.4, blue: 0.8)
            }
            project.mediaPool[0].width = 320
            project.mediaPool[0].height = 180
            try FileManager.default.createDirectory(at: editor.mediaDir, withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: url, to: editor.mediaDir.appending(path: project.mediaPool[0].relativePath))
        }
        return project
    }

    /// Check the native scroll view, since a seek can update the clock yet leave a stale window.
    @Test @MainActor func repeatingTimecodeAfterPanningRevealsTheSameFrame() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        let project = Fixture.project(count: 180)
        editor.makeProject(project)
        let (window, view) = host(ClipShadowsRootView().environmentObject(editor),
                                  size: CGSize(width: 1040, height: 620))
        defer { window.close() }
        await settle(0.3)
        editor.setZoom(48)
        try #require(editor.goToTimecode("00:00:04:00"))
        await settle(0.2)
        let scroll = try #require(timeline(in: view, length: project.totalDuration * 48))
        for burst in [false, true] {
            let x = 4.0 * 48
            scroll.contentView.scroll(to: NSPoint(x: 1200, y: 0))
            scroll.reflectScrolledClipView(scroll.contentView)
            await settle(0.1)
            try #require(scroll.documentVisibleRect.minX > x)
            // Editing without moving the clock should preserve that pan.
            editor.edit("Rename", preview: false) { $0.name += "!" }
            await settle(0.1)
            #expect(scroll.documentVisibleRect.minX > x)
            if burst { editor.seek(to: 30) }
            try #require(editor.goToTimecode("00:00:04:00"))
            await settle(0.15)
            #expect(editor.playhead == 4)
            #expect(scroll.documentVisibleRect.minX <= x && x <= scroll.documentVisibleRect.maxX)
        }
    }

    /// A wider window moves the view back by itself. Asking for the end again must still show it.
    @Test @MainActor func goingToTheEndAfterAResizeRevealsThePlayhead() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        let project = Fixture.project(count: 180)
        editor.makeProject(project)
        let (window, view) = host(ClipShadowsRootView().environmentObject(editor),
                                  size: CGSize(width: 1040, height: 620))
        defer { window.close() }
        await settle(0.3)
        editor.setZoom(48)
        await settle(0.2)
        let scroll = try #require(timeline(in: view, length: project.totalDuration * 48))
        let x = project.totalDuration * 48
        editor.seek(to: project.totalDuration)
        await settle(0.2)
        try #require(scroll.documentVisibleRect.minX <= x && x <= scroll.documentVisibleRect.maxX)
        window.setContentSize(CGSize(width: 1700, height: 620))
        await settle(0.3)
        window.setContentSize(CGSize(width: 1040, height: 620))
        await settle(0.3)
        try #require(scroll.documentVisibleRect.maxX < x, "the resize no longer moves the view")
        editor.seek(to: project.totalDuration)
        await settle(0.2)
        #expect(scroll.documentVisibleRect.minX <= x && x <= scroll.documentVisibleRect.maxX)
    }

    /// CS_ZOOM_PROBE=1 adds 50 measured jumps at each scale and project size.
    @Test @MainActor func zoomedTimelineFollowsLongJumps() async throws {
        let measure = ProcessInfo.processInfo.environment["CS_ZOOM_PROBE"] == "1"
        for count in measure ? [180, 1_000, 5_000] : [180] {
            let fixture = try Fixture()
            defer { fixture.cleanUp() }
            let editor = EditorStore(root: fixture.root, previewEnabled: false)
            let project = try await timelineProject(count, fixture: fixture, editor: editor)
            editor.makeProject(project)
            let (window, view) = host(ClipShadowsRootView().environmentObject(editor),
                                      size: CGSize(width: 1040, height: 620))
            defer { window.close() }
            await settle(0.3)
            for zoom in measure ? [48.0, 8.0, 2.0] : [48.0, 8.0] {
                editor.setZoom(zoom)
                view.layoutSubtreeIfNeeded()
                await settle(0.2)
                let scroll = try #require(timeline(in: view, length: project.totalDuration * zoom))
                // Move within the same drawing window. A playhead at 40
                // points is drawn but offscreen, so the editor must scroll.
                editor.seek(to: 0)
                view.layoutSubtreeIfNeeded()
                // Let the previous scale's programmatic seek finish before
                // simulating an independent pan with the native clip view.
                await settle(0.1)
                #expect(scroll.documentVisibleRect.minX == 0)
                scroll.contentView.scroll(to: NSPoint(x: 88, y: 0))
                scroll.reflectScrolledClipView(scroll.contentView)
                await settle(0.1)
                #expect(scroll.documentVisibleRect.minX == 88)
                editor.seek(to: 40 / zoom)
                await settle(0.1)
                #expect(scroll.documentVisibleRect.minX <= 40)
                let jumps = measure ? (0..<55).map { Double((487 * $0 + 27) % count * 5 + 1) }
                    : [project.totalDuration, 0, 411, 126]
                var times = [Double]()
                var late = 0
                for (i, time) in jumps.enumerated() {
                    let start = ProcessInfo.processInfo.systemUptime
                    editor.seek(to: time)
                    view.layoutSubtreeIfNeeded()
                    let elapsed = 1_000 * (ProcessInfo.processInfo.systemUptime - start)
                    if i >= 5 { times.append(elapsed) }
                    let x = time * zoom
                    func isVisible() -> Bool {
                        let bounds = scroll.documentVisibleRect
                        return x >= bounds.minX - 0.5 && x <= bounds.maxX + 0.5
                    }
                    if !isVisible() { late += 1 }
                    try await Task.sleep(for: .milliseconds(16))
                    if !isVisible() { await settle(0.2) }
                    #expect(editor.playhead == time)
                    try #require(isVisible(), "Playhead at \(x) outside \(scroll.documentVisibleRect)")
                }
                if measure {
                    times.sort()
                    print("ZOOM", count, zoom, "p50 p95 max", times[25], times[47], times[49],
                          "over 16.7 ms", times.filter { $0 > 16.7 }.count, "late including warmup", late)
                }
            }
            #expect(editor.project == project)
        }
    }

    @Test(.enabled(if: ProcessInfo.processInfo.environment["CS_PAN_PROBE"] == "1"))
    @MainActor func panTimelineAtFourScales() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        let project = try await timelineProject(1_000, fixture: fixture, editor: editor)
        editor.makeProject(project)
        let (window, view) = host(ClipShadowsRootView().environmentObject(editor),
                                  size: CGSize(width: 1040, height: 620))
        defer { window.close() }
        await settle(0.3)
        for zoom in [48.0, 8.0, 2.0, 1.0] {
            editor.setZoom(zoom)
            await settle(0.2)
            let scroll = try #require(timeline(in: view, length: project.totalDuration * zoom))
            // A ten-point pan usually stays inside the current drawing area.
            // At 180 points each step also exercises its replacement. Wrap
            // before the end so clamping never turns the test into idle time.
            let span = Int(project.totalDuration * zoom) - 1_200
            try #require(span > 180)
            for step in [10, 180] {
                var times = [Double]()
                for i in 0..<130 {
                    let left = CGFloat((step * i) % span + 13)
                    let start = ProcessInfo.processInfo.systemUptime
                    scroll.contentView.scroll(to: NSPoint(x: left, y: 0))
                    scroll.reflectScrolledClipView(scroll.contentView)
                    view.layoutSubtreeIfNeeded()
                    if i >= 10 { times.append(1_000 * (ProcessInfo.processInfo.systemUptime - start)) }
                    try #require(abs(scroll.documentVisibleRect.minX - left) < 0.5)
                    try await Task.sleep(for: .milliseconds(16))
                    try #require(abs(scroll.documentVisibleRect.minX - left) < 0.5)
                }
                times.sort()
                print(step == 10 ? "PAN" : "FASTPAN", zoom, "p50 p95 max", times[60], times[113], times[119],
                      "over 16.7 ms", times.filter { $0 > 16.7 }.count)
            }
        }
        #expect(editor.playhead == 0)
        #expect(editor.project == project)
    }

    /// Renders the main window, settings and the export sheet in light and dark appearances.
    /// Set CLIPSHADOWS_SCREENSHOT_DIR to an unused folder to keep the PNG files.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["CLIPSHADOWS_SCREENSHOT_DIR"] != nil))
    @MainActor func renderReviewScreenshots() async throws {
        let output = URL(fileURLWithPath: try #require(ProcessInfo.processInfo.environment["CLIPSHADOWS_SCREENSHOT_DIR"]))
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        let empty = EditorStore(root: fixture.root.appending(path: "Empty"), previewEnabled: false)
        let sample = try await SampleProject.make(in: editor.mediaDir)
        editor.makeProject(sample)
        editor.selectClip(editor.project.clips.dropFirst().first?.id)
        editor.seek(to: 5)
        editor.exportRange = 4..<8
        // AppKit cacheDisplay omits AVPlayer's separate video surface. Supply the very
        // same frame from the composition, inside the test window only.
        let timeline = try await CompositionBuilder.build(project: sample, resolveURL: editor.resolver(for: sample))
        let generator = AVAssetImageGenerator(asset: timeline.composition)
        generator.videoComposition = timeline.videoComposition
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero
        let still = try await generator.image(at: CompositionBuilder.time(editor.playhead)).image
        func showFrame(in view: NSView) -> Bool {
            if let monitor = view as? AVPlayerView {
                let image = NSImageView(frame: monitor.bounds)
                image.image = NSImage(cgImage: still, size: .zero)
                image.imageScaling = .scaleProportionallyUpOrDown
                monitor.addSubview(image)
                return true
            }
            return view.subviews.contains { showFrame(in: $0) }
        }
        let library = try #require(editor.library)
        var previous = Fixture.project()
        previous.name = "Evening on the lake"
        let saved = try library.create(previous)
        previous.name = "Later edit"
        _ = try library.save(previous, replacing: saved)
        try FileManager.default.removeItem(at: saved.url)
        editor.lastExport = [fixture.root.appending(path: "Sample.mov")]
        let views: [(String, AnyView, CGSize)] = [
            ("projects", AnyView(WorkspaceSheet(choice: .projects).environmentObject(editor)), CGSize(width: 540, height: 440)),
            ("settings-export-privacy", AnyView(LibrarySettings().environmentObject(editor)), CGSize(width: 520, height: 330)),
            ("main-minimum", AnyView(ClipShadowsRootView().environmentObject(editor)), CGSize(width: 1040, height: 620)),
            ("contrast-editor", AnyView(ClipShadowsRootView().environmentObject(editor)), CGSize(width: 1040, height: 620)),
            ("contrast-search", AnyView(MomentSearchSheet(project: sample, query: "valley").environmentObject(editor)),
             CGSize(width: 600, height: 454)),
            ("main-standard", AnyView(ClipShadowsRootView().environmentObject(editor)), CGSize(width: 1340, height: 840)),
            ("main-empty", AnyView(ClipShadowsRootView().environmentObject(empty)), CGSize(width: 1100, height: 700)),
            ("settings", AnyView(EditorSettings().environmentObject(editor)), CGSize(width: 520, height: 330)),
            ("match", AnyView(MomentSearchSheet(project: sample, query: "valley").environmentObject(editor)), CGSize(width: 600, height: 454)),
            ("moments", AnyView(WorkspaceSheet(choice: .moments).environmentObject(editor)), CGSize(width: 600, height: 454)),
            ("export-sheet", AnyView(WorkspaceSheet(choice: .export).environmentObject(editor)), CGSize(width: 480, height: 470)),
            ("shortcuts", AnyView(WorkspaceSheet(choice: .shortcuts).environmentObject(editor)), CGSize(width: 450, height: 650))
        ]
        // Production defaults to Dark. Let the test window choose its
        // appearance without changing the user's per-room preference.
        let suite = StudioTestSpace.suite("EditorReview")
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set("System", forKey: "editorAppearance")
        for (name, view, size) in views {
            var lightImage: Data?
            for dark in [false, true] {
                // macOS can resolve the named high-contrast appearance to
                // ordinary Aqua. Also exercise the editor's own stronger
                // borders and motion policy, without changing global settings.
                let enhanced = name.hasPrefix("contrast-")
                let support = EditorDisplay(emphasizeSelection: enhanced, reduceMotion: enhanced)
                let (window, hosting) = host(view.defaultAppStorage(defaults).environment(\.additionalEditorSupport, support),
                                             size: size, dark: dark)
                let requested: NSAppearance.Name = enhanced
                    ? (dark ? .accessibilityHighContrastDarkAqua : .accessibilityHighContrastAqua)
                    : (dark ? .darkAqua : .aqua)
                let expected = try #require(NSAppearance(named: requested))
                window.appearance = expected
                await settle(0.8)
                #expect(hosting.effectiveAppearance.name == expected.name, "\(name) used the wrong appearance")
                print("REVIEW", name, "requested", requested.rawValue, "effective", hosting.effectiveAppearance.name.rawValue,
                      "additional support", enhanced)
                if name == "main-minimum" || name == "main-standard" || name == "contrast-editor" {
                    #expect(showFrame(in: hosting))
                }
                let frame = window.contentView?.superview ?? hosting
                // WindowServer draws the glass toolbar separately. Compare the content
                // area only, excluding the inactive title bar and its unrendered controls.
                let content = frame.convert(window.contentLayoutRect, from: nil).intersection(frame.bounds)
                let bitmap = try #require(frame.bitmapImageRepForCachingDisplay(in: content))
                frame.cacheDisplay(in: content, to: bitmap)
                let png = try #require(bitmap.representation(using: .png, properties: [:]))
                if dark {
                    #expect(lightImage != png, "\(name) rendered identical light and dark images")
                } else {
                    lightImage = png
                }
                try png.write(to: output.appending(path: "\(name)-\(dark ? "dark" : "light").png"))
                window.close()
            }
        }
    }
}
