#if DEBUG
import Combine
import SwiftUI
import Foundation
import VideoShadowsUI

/// Enabled only in the separately identified debug app, with an isolated test library.
@MainActor
enum StudioProbe {
    static func checkAccessibility(audit: Room? = nil, photoSelected: Bool = false, pressRecent: Bool = false, editing: Bool = false,
                                   press: String? = nil, clock: String? = nil, split: Bool = false,
                                   enterTimecode: String? = nil) async -> String {
        var entry: AXUIElement?
        var guidance: String?
        var displayedTime: String?
        var splitEnabled: Bool?
        var control: AXUIElement?
        var rail = Set<String>(), clipped = Set<String>()
        var leading = CGFloat.infinity, transferIsVisible = false
        var missingNames = 0
        var controls = 0
        var recentAction: AXUIElement?
        let pid = getpid()
        // An in-process AX query is answered on the calling thread, and SwiftUI then updates its
        // view graph there. Walk on the main actor so the probe never drives SwiftUI off-main.
        func readWindows() -> ([String], Int) {
            var labels: [String] = []
            var unlabeled = 0
            func text(_ element: AXUIElement, _ attribute: String) -> String? {
                var value: CFTypeRef?
                guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success,
                      let string = value as? String, !string.isEmpty else { return nil }
                return string
            }
            func frame(_ element: AXUIElement) -> CGRect {
                var origin = CGPoint.zero, size = CGSize.zero
                var position: CFTypeRef?, extent: CFTypeRef?
                guard AXUIElementCopyAttributeValue(element, kAXPositionAttribute as CFString, &position) == .success,
                      AXUIElementCopyAttributeValue(element, kAXSizeAttribute as CFString, &extent) == .success,
                      let position, let extent,
                      CFGetTypeID(position) == AXValueGetTypeID(), CFGetTypeID(extent) == AXValueGetTypeID(),
                      AXValueGetValue(position as! AXValue, .cgPoint, &origin),
                      AXValueGetValue(extent as! AXValue, .cgSize, &size) else { return .null }
                return CGRect(origin: origin, size: size)
            }
            func walk(_ element: AXUIElement, _ depth: Int, window: CGRect = .null) {
                // The menu bar lists system items such as recent documents. Only check app windows.
                let role = text(element, kAXRoleAttribute) ?? ""
                guard depth < 40, role != kAXMenuBarRole else { return }
                let window = role == kAXWindowRole && audit != nil ? frame(element) : window
                let label = text(element, kAXTitleAttribute) ?? text(element, kAXDescriptionAttribute)
                if let label { labels.append(label) }
                if role == kAXTextFieldRole, text(element, kAXIdentifierAttribute) == "studio.timecode.entry" {
                    entry = element
                    guidance = text(element, kAXHelpAttribute)
                }
                let button = [kAXButtonRole, kAXMenuButtonRole, kAXPopUpButtonRole].contains(role)
                if button || audit != nil && [kAXSliderRole, kAXCheckBoxRole, kAXRadioButtonRole,
                     kAXIncrementorRole, kAXTextFieldRole, kAXTextAreaRole, kAXComboBoxRole].contains(role) {
                    let subrole = text(element, kAXSubroleAttribute) ?? ""
                    // AppKit names window controls and stepper or scrollbar parts by subrole.
                    let windowButton = ["AXCloseButton", "AXMinimizeButton", "AXZoomButton", "AXFullScreenButton"].contains(subrole)
                    if button && label == nil && !windowButton { unlabeled += 1 }
                    if !windowButton && !["AXIncrementArrow", "AXDecrementArrow", "AXIncrementPage", "AXDecrementPage"].contains(subrole) {
                        controls += 1
                        if label == nil && text(element, kAXPlaceholderValueAttribute) == nil { missingNames += 1 }
                        if let label {
                            let identifier = text(element, kAXIdentifierAttribute)
                            if identifier == "studio.timecode" { displayedTime = text(element, kAXValueAttribute) }
                            if identifier == "studio.split" {
                                var enabled: CFTypeRef?
                                if AXUIElementCopyAttributeValue(element, kAXEnabledAttribute as CFString, &enabled) == .success {
                                    splitEnabled = enabled as? Bool
                                }
                            }
                            let isRoom = identifier == "studio." + label
                            if identifier == "studio.transfer", audit?.action == label {
                                let bounds = frame(element)
                                transferIsVisible = !bounds.isEmpty && window.contains(bounds)
                            }
                            if isRoom, audit != nil {
                                let bounds = frame(element)
                                if bounds.isEmpty || !window.contains(bounds) { clipped.insert(label) }
                                leading = min(leading, bounds.minX - window.minX)
                                rail.insert(label)
                            }
                            if role == kAXButtonRole, press == label, isRoom == (Room(rawValue: label) != nil) {
                                control = element
                            }
                            if role == kAXButtonRole, label == "Add Screenshot 2026-12-15 at 01.00.00.png to Edit" {
                                recentAction = element
                            }
                        }
                    }
                }
                var children: CFTypeRef?
                if AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &children) == .success,
                   let list = children as? [AXUIElement] { list.forEach { walk($0, depth + 1, window: window) } }
            }
            walk(AXUIElementCreateApplication(pid), 0)
            return (labels, unlabeled)
        }
        let (labels, unlabeledButtons) = readWindows()
        if let enterTimecode {
            // A popover joins the AX tree when its window is presented.
            // Wait for that signal before sending the single text edit.
            let deadline = ContinuousClock.now + .seconds(2)
            while entry == nil && ContinuousClock.now < deadline {
                do { try await Task.sleep(for: .milliseconds(40)) }
                catch { return "FAILED interrupted waiting for timecode entry" }
                _ = readWindows()
            }
            guard let entry else { return "FAILED missing timecode entry" }
            var existing: CFTypeRef?
            guard AXUIElementCopyAttributeValue(entry, kAXValueAttribute as CFString, &existing) == .success,
                  let current = existing as? String else { return "FAILED unreadable timecode" }
            // Deliver a real text edit inside our own popover. Setting
            // AXValue alone can bypass SwiftUI's text change notification.
            _ = AXUIElementSetAttributeValue(entry, kAXFocusedAttribute as CFString, kCFBooleanTrue)
            let editors = NSApp.windows.compactMap { $0.firstResponder as? NSTextView }
            guard let editor = editors.first(where: { $0.string == current && $0.isEditable }) else {
                return "FAILED timecode field did not receive editing focus"
            }
            editor.insertText(enterTimecode, replacementRange: NSRange(location: 0, length: current.utf16.count))
            guard editor.string == enterTimecode else { return "FAILED timecode text replacement" }
            return "AX entered \(enterTimecode) help=\(guidance ?? "none")"
        }
        if let clock {
            let menu = NSApp.mainMenu?.item(withTitle: "Timeline")?.submenu
            if let menu, let window = NSApp.windows.first(where: { $0.isVisible && $0.frame.width > 700 }) {
                refreshMenu(menu, in: window)
            }
            let menuEnabled = menu?.item(withTitle: "Split at Playhead")?.isEnabled
            let ok = displayedTime == "Playhead \(clock)" && splitEnabled == split && menuEnabled == split
            return (ok ? "" : "FAILED ") + "AX playhead \(displayedTime ?? "missing") " +
                "split=\(String(describing: splitEnabled)) menu=\(String(describing: menuEnabled)) expected=\(clock)/\(split)"
        }
        if let audit {
            let expected = audit == .edit
                ? ["Export", "Projects", "Add Marker", "Marker options", "Open Stream"] +
                    (photoSelected ? ["Photo duration in seconds", "Photo duration in frames"] : [])
                : [audit.action]
            // On a low display macOS 27.0.1 may put the room's action in the overflow menu. The menu bar still has it.
            let window = NSApp.windows.first { $0.isVisible && $0.frame.width > 700 }
            let inMenus = NSApp.mainMenu?.items.contains { $0.submenu?.item(withTitle: audit.action) != nil } == true
            let overflowed = window.map { onLowDisplay($0) && isInOverflow(audit.action, $0) } == true && inMenus
            let missing = expected.filter { !labels.contains($0) && !(overflowed && $0 == audit.action) }
            // Only Stream may offer to go live. Elsewhere the words would teach people the button is harmless.
            if audit != .stream && labels.contains("Go Live") { clipped.insert("Go Live outside Stream") }
            if audit != .edit && !transferIsVisible && !overflowed { clipped.insert(audit.action) }
            let ok = missingNames == 0 && missing.isEmpty && clipped.isEmpty && rail == Set(Room.allCases.map(\.rawValue))
            return (ok ? "" : "FAILED ") + "AX room \(audit.rawValue) controls=\(controls) rail=\(rail.count) " +
                "unnamed=\(missingNames) missing=\(missing) inset=\(leading) clipped=\(clipped.sorted())" + (overflowed ? " action in overflow menu" : "")
        }
        if let press {
            guard let control, AXUIElementPerformAction(control, kAXPressAction as CFString) == .success else {
                return "FAILED could not press \(press)"
            }
            return "AX pressed \(press)"
        }
        let editorControls = ["Export", "Hide Library", "Show Library", "Projects", "Hide Inspector", "Show Inspector",
                      "Show Timeline", "Hide Timeline"].filter(labels.contains)
        if editing {
            guard editorControls.contains("Export"), editorControls.contains("Projects") else {
                return "FAILED restoring Edit toolbar"
            }
            return "AX restored Edit toolbar"
        }
        guard editorControls.isEmpty else { return "FAILED editor controls in Capture \(editorControls)" }
        let expected = ["Settings", "More options", "Capture Region", "Capture Window", "Capture Display",
                        "Recover", "Show unfinished files in Finder", "Open Screenshot 2026-12-15",
                        "Add Screenshot 2026-12-15 at 01.00.00.png to Edit"]
        if pressRecent {
            guard let recentAction, AXUIElementPerformAction(recentAction, kAXPressAction as CFString) == .success else {
                return "FAILED pressing recent capture. Available \(labels.filter { $0.contains("Add") })"
            }
        }
        let missing = expected.filter { name in !labels.contains { $0.contains(name) } }
        let result = "AX labels=\(labels.count) missing=\(missing) unnamed buttons=\(unlabeledButtons)"
        guard missing.isEmpty && unlabeledButtons == 0 else { return "FAILED \(result) \(labels)" }
        return result
    }

    private static func refreshMenu(_ menu: NSMenu, in window: NSWindow) {
        // SwiftUI refreshes commands when tracking starts. Reading a closed menu can
        // still return the previous room's commands. Never choose a link in the probe.
        let cancel: @MainActor @Sendable () -> Void = { [weak menu] in menu?.cancelTracking() }
        let close = Timer(timeInterval: 0.15, repeats: false) { _ in
            MainActor.assumeIsolated { cancel() }
        }
        RunLoop.main.add(close, forMode: .eventTracking)
        menu.popUp(positioning: nil, at: NSPoint(x: 70, y: 130), in: window.contentView)
        close.invalidate()
    }

    private static func onLowDisplay(_ window: NSWindow) -> Bool { (window.screen?.visibleFrame.height ?? 0) < 820 }
    private static func isInOverflow(_ label: String, _ window: NSWindow) -> Bool {
        window.toolbar?.items.first { $0.label == label }?.isVisible == false
    }

    /// In a small window macOS moves toolbar buttons into its overflow menu, which can't be read while closed. On a
    /// display too low for the usual window, like GitHub's, macOS 27.0.1 does it at every width.
    /// People can still use the View menu there, so the visit does too.
    private static func pressInspector(in window: NSWindow) async -> String {
        let overflowed = (window.frame.width < 1200 || onLowDisplay(window)) && isInOverflow("Inspector", window)
        guard overflowed else { return await checkAccessibility(press: "Inspector") }
        for menu in NSApp.mainMenu?.items.compactMap(\.submenu) ?? [] where menu.title == "View" {
            refreshMenu(menu, in: window)
            if let index = menu.items.firstIndex(where: { ["Show Inspector", "Hide Inspector"].contains($0.title) && $0.isEnabled }) {
                menu.performActionForItem(at: index)
                return "menu pressed Inspector"
            }
        }
        return "FAILED could not press Inspector in the View menu"
    }

    /// Drag Import's columns to both ends in the smallest window, hiding and showing its inspector after each. The page must
    /// stay inside the window. macOS stops an app whose window never settles, which ends the visit here.
    private static func dragImportColumns(_ model: VideoShadowsUI.AppModel, in window: NSWindow) async throws -> String {
        func splits(_ view: NSView) -> [NSSplitView] { ((view as? NSSplitView).map { [$0] } ?? []) + view.subviews.flatMap(splits) }
        for (sidebar, inspector) in [(300.0, 420.0), (180.0, 260.0), (300.0, 420.0)] {
            for _ in 0..<4 {
                let columns = splits(window.contentView!).filter { $0.isVertical && $0.arrangedSubviews.count > 1 }
                guard !columns.isEmpty else { return "FAILED Import has no columns" }
                if columns.count == 2 { columns[0].setPosition(columns[0].bounds.width - inspector, ofDividerAt: 0) }
                columns.last?.setPosition(sidebar, ofDividerAt: 0)
                try await Task.sleep(for: .milliseconds(300))
                let end = columns[0].convert(columns[0].bounds, to: nil).maxX
                guard end <= window.frame.width + 0.5 else { return "FAILED Import ends at \(end) in a window of \(window.frame.width)" }
                model.showInspector.toggle()
                try await Task.sleep(for: .milliseconds(300))
            }
        }
        return "Import's columns stay inside the window"
    }

    private static func checkHelp(for room: Room, window: NSWindow) -> String {
        guard let help = NSApp.helpMenu else { return "FAILED missing Help menu" }
        refreshMenu(help, in: window)
        let titles = help.items.filter { !$0.isHidden && !$0.isSeparatorItem }.map(\.title)
        let local: [Room: String] = [.download: "Show Activity Log", .voice: "Set Up Voice Engine…",
                                     .edit: "Edit Keyboard Shortcuts", .stream: "Keyboard Shortcuts"]
        let common = ["Shadow Studio Help", "Release Notes", "View Shadow Studio Releases", "Report a Problem",
                      "Save Support Report…", "Remove Shadow Studio"]
        let correct = common.allSatisfy { name in titles.filter { $0 == name }.count == 1 }
        let current = local.allSatisfy { key, name in titles.contains(name) == (room == key || room == .download && name == "Keyboard Shortcuts") }
        return correct && current ? "Help verified \(room.rawValue)" : "FAILED Help \(room.rawValue) \(titles)"
    }

    /// One step of scripts/quit-stress.py. Each launch performs a single scenario and requests Quit
    /// exactly as the menu does, so the harness can time the exit and inspect the next launch.
    static func quitStress(_ workspace: Workspace, scenario: String, root: URL, env: [String: String],
                           note: (String) -> Void) async {
        let parts = scenario.split(separator: ":").map(String.init)
        let source = URL(fileURLWithPath: env["STUDIO_STRESS_SOURCE"] ?? root.appendingPathComponent("test.mp4").path)
        let bytes = ((try? FileManager.default.attributesOfItem(atPath: source.path))?[.size] as? Int64) ?? -1
        func quit() {
            note("quit at \(String(format: "%.3f", Date().timeIntervalSince1970)) room=\(workspace.room.rawValue) " +
                 "transferring=\(workspace.transferring)")
            NSApp.terminate(nil)
        }
        do {
            try await Task.sleep(for: .milliseconds(Int(env["STUDIO_STRESS_SETTLE"] ?? "400") ?? 400))
            switch parts.first {
            case "setup":
                await workspace.editor.receive([root.appendingPathComponent("test.mp4")])
                workspace.editor.caption("Stress")
                guard workspace.editor.flush() else { throw CocoaError(.fileWriteUnknown) }
                note("integrity " + (await workspace.editor.integrityReport(sourceName: source.deletingPathExtension().lastPathComponent, sourceBytes: bytes)))
                quit()
            case "latency":
                // Main-thread time to open each room and draw it once, first visit then a return visit.
                guard let window = NSApp.windows.first(where: { $0.isVisible && $0.frame.width > 700 }) else {
                    throw CocoaError(.fileReadUnknown)
                }
                var first: [String] = [], again: [String] = []
                for pass in 0..<2 {
                    for room in [Room.capture, .download, .wire, .voice, .stream, .edit] {
                        let t = ContinuousClock.now
                        workspace.select(room)
                        window.contentView?.layoutSubtreeIfNeeded()
                        window.displayIfNeeded()
                        let ms = t.duration(to: .now) / .milliseconds(1)
                        (pass == 0 ? { first.append("\(room.rawValue)=\(Int(ms))") } : { again.append("\(room.rawValue)=\(Int(ms))") })()
                        try await Task.sleep(for: .milliseconds(room == .download ? 1500 : 500))
                    }
                }
                note("latency first " + first.joined(separator: " "))
                note("latency again " + again.joined(separator: " "))
                quit()
            case "editloop" where parts.count == 2:
                // Repeated returns to Edit from a light room, for interleaved timing and sampling.
                guard let window = NSApp.windows.first(where: { $0.isVisible && $0.frame.width > 700 }),
                      let count = Int(parts[1]), count > 0 else { throw CocoaError(.fileReadUnknown) }
                var samples: [Int] = []
                for _ in 0..<count {
                    workspace.select(.wire)
                    window.contentView?.layoutSubtreeIfNeeded()
                    window.displayIfNeeded()
                    try await Task.sleep(for: .milliseconds(150))
                    let t = ContinuousClock.now
                    workspace.select(.edit)
                    window.contentView?.layoutSubtreeIfNeeded()
                    window.displayIfNeeded()
                    samples.append(Int(t.duration(to: .now) / .microseconds(1)))
                    try await Task.sleep(for: .milliseconds(150))
                }
                let sorted = samples.sorted()
                note("editloop median_us=\(sorted[sorted.count / 2]) max_us=\(sorted.last ?? 0) n=\(count)")
                quit()
            case "verify":
                note("integrity " + (await workspace.editor.integrityReport(sourceName: source.deletingPathExtension().lastPathComponent, sourceBytes: bytes)))
                quit()
            case "room" where parts.count == 3:
                guard let room = Room(rawValue: parts[1]), let delay = Int(parts[2]) else { throw CocoaError(.formatting) }
                workspace.select(room)
                if delay > 0 { try await Task.sleep(for: .milliseconds(delay)) }
                quit()
            case "complete":
                workspace.select(.capture)
                workspace.capture?.seedSavedImage(source)
                await workspace.transfer()
                quit()
            case "transfer", "kill", "repeat", "direct":
                guard parts.count == 2 else { throw CocoaError(.formatting) }
                guard let delay = Int(parts[1]) else { throw CocoaError(.formatting) }
                if parts[0] == "direct" {
                    Task { await workspace.editor.receive([source]) }
                } else {
                    workspace.select(.capture)
                    workspace.capture?.seedSavedImage(source)
                    Task { await workspace.transfer() }
                    if parts[0] == "repeat" {
                        for _ in 0..<8 { Task { await workspace.transfer() } }
                    }
                }
                await Task.yield()
                if delay > 0 { try await Task.sleep(for: .milliseconds(delay)) }
                guard parts[0] == "kill" else { quit(); break }
                // Simulates a crash or force quit: no shutdown, no save.
                note("kill at \(String(format: "%.3f", Date().timeIntervalSince1970)) transferring=\(workspace.transferring)")
                kill(getpid(), SIGKILL)
            default:
                throw CocoaError(.formatting)
            }
        } catch {
            note("FAILED " + error.localizedDescription)
            NSApp.terminate(nil)
        }
    }

    /// Render the window's own views. A video surface may be absent from a view
    /// cache, so playback is verified by the editor's clock separately.
    static func render(_ window: NSWindow) throws -> NSBitmapImageRep {
        guard let content = window.contentView else { throw CocoaError(.fileWriteUnknown) }
        content.layoutSubtreeIfNeeded()
        let bounds = content.bounds
        guard let bitmap = content.bitmapImageRepForCachingDisplay(in: bounds) else {
            throw CocoaError(.fileWriteUnknown)
        }
        content.cacheDisplay(in: bounds, to: bitmap)
        // cacheDisplay omits the native window behind transparent views.
        guard let context = NSGraphicsContext(bitmapImageRep: bitmap) else { throw CocoaError(.fileWriteUnknown) }
        window.effectiveAppearance.performAsCurrentDrawingAppearance {
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = context
            window.backgroundColor.setFill()
            NSRect(x: 0, y: 0, width: bitmap.pixelsWide, height: bitmap.pixelsHigh).fill(using: .destinationOver)
            NSGraphicsContext.restoreGraphicsState()
        }
        return bitmap
    }

    /// What a person sees, not what the window declares. The room rail and the trailing column, where
    /// inspectors sit, must both have the expected background. Text must be readable against it, in the
    /// inspector itself when one is open.
    static func appearanceProblem(in window: NSWindow, dark: Bool, inspector: Bool = false) throws -> String? {
        let bitmap = try render(window)
        let width = bitmap.pixelsWide, height = bitmap.pixelsHigh
        guard let image = bitmap.cgImage, let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                      bytesPerRow: width * 4, space: space,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            throw CocoaError(.fileReadUnknown)
        }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let data = context.data else { throw CocoaError(.fileReadUnknown) }
        let pixels = data.assumingMemoryBound(to: UInt8.self)
        let linear = (0...255).map { value -> Double in
            let part = Double(value) / 255
            return part <= 0.04045 ? part / 12.92 : pow((part + 0.055) / 1.055, 2.4)
        }
        let scale = CGFloat(width) / max(1, bitmap.size.width)
        func region(_ x: Range<CGFloat>) -> [Double] {
            var values: [Double] = []
            for row in height * 15 / 100 ..< height * 88 / 100 {
                for column in Int(x.lowerBound * scale) ..< Int(x.upperBound * scale) {
                    let at = (row * width + column) * 4
                    values.append(0.2126 * linear[Int(pixels[at])] + 0.7152 * linear[Int(pixels[at + 1])]
                                  + 0.0722 * linear[Int(pixels[at + 2])])
                }
            }
            return values
        }
        func background(_ values: [Double]) -> Double {
            var bins = [Int](repeating: 0, count: 64)
            for value in values { bins[min(63, Int(value * 64))] += 1 }
            return (Double(bins.firstIndex(of: bins.max() ?? 0) ?? 0) + 0.5) / 64
        }
        func matches(_ luminance: Double) -> Bool { dark ? luminance < 0.18 : luminance > 0.5 }
        let rail = background(region(1..<5))
        guard matches(rail) else { return String(format: "rail background %.2f", rail) }
        let trailing = bitmap.size.width - 250 ..< bitmap.size.width - 16
        let paper = background(region(trailing))
        guard matches(paper) else { return String(format: "trailing background %.2f", paper) }
        // The system's own placeholder grey is a little over 3:1. Text left from the other appearance is near 1:1.
        let readable = region(inspector ? trailing : 80 ..< trailing.upperBound).filter { (max($0, paper) + 0.05) / (min($0, paper) + 0.05) >= 3 }.count
        return readable >= 40 ? nil : "text is unreadable (\(readable) clear pixels)"
    }

    /// The only app the probe runs in. The shipped app's identifier is this without ".test".
    private static let testApp = "studio.shadowfetch.shadowstudio.test"
    private static var streamOpened: AnyCancellable?
    static var started = false
    static func run(_ workspace: Workspace) async {
        let env = ProcessInfo.processInfo.environment
        guard !started, Bundle.main.bundleIdentifier == testApp,
              let path = env["STUDIO_PROBE"], env["CLIPSHADOWS_ROOT"] == path + "/edit",
              env["WIRESHADOWS_HOME"] == path + "/wire", env["VIDEOSHADOWS_HOME"] == path + "/imports",
              env["VOICESHADOWS_ROOT"] == nil, env["VOICESHADOWS_RUNTIME"] == nil,
              env["VOICESHADOWS_SUPPORT"] == path + "/voice"
            else { return }
        started = true
        let root = URL(fileURLWithPath: path, isDirectory: true)
        func note(_ text: String) {
            FileHandle.standardError.write(Data(("PROBE " + text + "\n").utf8))
        }
        // Every test build shares one settings file, and macOS keeps it per account, so a private home does not
        // separate two runs. Start from nothing. Only this app gets here, and only its own name is cleared.
        let settings = UserDefaults.standard
        settings.removePersistentDomain(forName: testApp)
        note(settings.persistentDomain(forName: testApp)?.isEmpty == false ? "FAILED to clear saved settings"
            : "started without saved settings")
        // Stream's preview takes a new settings name each time. Name it as soon as the room opens, so that
        // scripts/leftovers.py can remove the file even if this app is stopped.
        streamOpened = workspace.$room.first { $0 == .stream }.sink { _ in
            MainActor.assumeIsolated { note("settings " + (workspace.broadcast?.previewSettings ?? "FAILED unnamed")) }
        }
        if let scenario = env["STUDIO_QUIT_STRESS"] {
            await quitStress(workspace, scenario: scenario, root: root, env: env, note: note)
            return
        }
        do {
            let start = ContinuousClock.now
            try await Task.sleep(for: .milliseconds(400))
            guard let window = NSApp.windows.first(where: { $0.contentView != nil && $0.isVisible && $0.frame.width > 700 }),
                  let content = window.contentView else { throw CocoaError(.fileReadUnknown) }
            note("main window " + window.title)
            func snapshot(_ name: String) throws {
                // Capturing our own window is insufficient if it contains a live display.
                if let voice = workspace.voice {
                    guard voice.safeToSnapshot else { throw CocoaError(.userCancelled) }
                    if name == Room.voice.rawValue { note("verified synthetic Voice input") }
                }
                if let stream = workspace.broadcast {
                    guard stream.safeToSnapshot else { throw CocoaError(.userCancelled) }
                    if name == Room.stream.rawValue { note("verified muted synthetic Stream slate") }
                }
                let bitmap = try render(window)
                guard let png = bitmap.representation(using: .png, properties: [:]) else {
                    throw CocoaError(.fileWriteUnknown)
                }
                try png.write(to: root.appendingPathComponent(name + ".png"))
                note(name + " " + String(describing: content.bounds.size))
            }
            // A Mac with a small display gives every step the smallest window. STUDIO_PROBE_SMALL does that anywhere.
            let small = ProcessInfo.processInfo.environment["STUDIO_PROBE_SMALL"] != nil
            let roomy = small ? NSSize(width: 1120, height: 660) : NSSize(width: 1410, height: 820)
            if small { window.setContentSize(roomy) }
            note("window \(window.frame.size) display \(window.screen?.visibleFrame.size ?? .zero)")
            NSApp.appearance = NSAppearance(named: .darkAqua)
            UserDefaults.standard.set("Dark", forKey: "editorAppearance")
            try await Task.sleep(for: .milliseconds(300))
            try snapshot("empty")
            let files = ["test.mp4","sound.wav"].map { root.appendingPathComponent($0) }
            await workspace.editor.receive(files)
            workspace.editor.caption("Field Notes")
            guard workspace.editor.verifyFixture() else { throw CocoaError(.fileReadCorruptFile) }
            note("two sources and one caption")
            guard workspace.editor.flush() else { throw CocoaError(.fileWriteUnknown) }
            let played = try await workspace.editor.checkPlayback()
            note("preview advanced to \(played) seconds")
            // No unrelated state changes between seeks. Both the transport
            // value and the action under the playhead have to update in-place.
            for time in [0.0, 1.0, 0.0] {
                let clock = workspace.editor.seekForProbe(to: time)
                try await Task.sleep(for: .milliseconds(250))
                note(await checkAccessibility(clock: clock, split: time > 0))
            }
            guard let menu = NSApp.mainMenu?.item(withTitle: "Timeline")?.submenu,
                  let jump = NSEvent.keyEvent(with: .keyDown, location: .zero,
                      modifierFlags: [.command], timestamp: ProcessInfo.processInfo.systemUptime,
                      windowNumber: window.windowNumber, context: nil, characters: "j",
                      charactersIgnoringModifiers: "j", isARepeat: false, keyCode: 38),
                  menu.performKeyEquivalent(with: jump) else {
                note("FAILED timecode command did not accept ⌘J")
                throw CocoaError(.fileReadUnknown)
            }
            for input in ["00:00:00:30", "00:00:00:15"] {
                let edit = await checkAccessibility(enterTimecode: input)
                note(edit)
                guard !edit.hasPrefix("FAILED") else { throw CocoaError(.fileReadUnknown) }
                try await Task.sleep(for: .milliseconds(200))
                note(await checkAccessibility(press: "Go"))
                try await Task.sleep(for: .milliseconds(250))
            }
            let result = await checkAccessibility(clock: "00:00:00:15", split: true)
            note(result)
            guard !result.hasPrefix("FAILED") else { throw CocoaError(.fileReadUnknown) }
            note("timecode shortcut verified")
            let targets = workspace.editor.timelineTargetsForProbe
            guard targets.count == 3 else { throw CocoaError(.fileReadCorruptFile) }
            for target in targets {
                let action = await checkAccessibility(press: target.label)
                note(action)
                try await Task.sleep(for: .milliseconds(250))
                guard !action.hasPrefix("FAILED"), workspace.editor.focusedForProbe(target.id) else {
                    note("FAILED timeline selection or seek for \(target.label)")
                    throw CocoaError(.fileReadUnknown)
                }
                note("AX timeline selected \(target.label)")
            }
            _ = workspace.editor.seekForProbe(to: played)
            try await Task.sleep(for: .milliseconds(200))
            try snapshot("edit")
            NSApp.appearance = NSAppearance(named: .aqua)
            UserDefaults.standard.set("Light", forKey: "editorAppearance")
            window.setContentSize(NSSize(width: 1120, height: 660))
            try await Task.sleep(for: .milliseconds(550))
            note("compact " + (await checkAccessibility(audit: .edit)))
            try snapshot("compact")
            window.setContentSize(roomy)
            NSApp.appearance = NSAppearance(named: .darkAqua)
            UserDefaults.standard.set("Dark", forKey: "editorAppearance")
            note(await checkAccessibility(press: "Hide Inspector"))
            try await Task.sleep(for: .milliseconds(300))
            let id = workspace.editor.projectID
            for room in [Room.download, .wire, .voice, .stream, .capture, .edit] {
                let t = ContinuousClock.now
                workspace.select(room)
                try await Task.sleep(for: .milliseconds(room == .download ? 3800 : 900))
                guard workspace.room == room, workspace.editor.projectID == id else { throw CocoaError(.fileReadUnknown) }
                note(checkHelp(for: room, window: window))
                if room == .download {
                    let startup = ContinuousClock.now + .seconds(10)
                    while workspace.downloads?.model.engineState.isRunning != true ||
                            workspace.downloads?.model.onboarded != false {
                        guard ContinuousClock.now < startup else {
                            note("FAILED Import engine did not start")
                            throw CocoaError(.fileReadUnknown)
                        }
                        try await Task.sleep(for: .milliseconds(100))
                    }
                    note("bundled Import engine running")
                    note(workspace.downloads?.model.showInspector == true ? "inspector independent" : "FAILED Import inherited Edit inspector")
                    for shown in [false, true] {
                        note(await pressInspector(in: window))
                        try await Task.sleep(for: .milliseconds(450))
                        guard workspace.downloads?.model.showInspector == shown else {
                            note("FAILED Inspector did not change to shown=\(shown)")
                            throw CocoaError(.fileReadUnknown)
                        }
                    }
                    note("AX cycled Import inspector")
                    guard window.sheets.isEmpty else {
                        note("FAILED first-use Import sheet interrupted editing")
                        throw CocoaError(.fileReadUnknown)
                    }
                    try snapshot("Import-welcome")
                    note(await checkAccessibility(press: "Get Started"))
                    let dismissal = ContinuousClock.now + .seconds(3)
                    while workspace.downloads?.model.onboarded != true {
                        guard ContinuousClock.now < dismissal else { throw CocoaError(.fileReadUnknown) }
                        try await Task.sleep(for: .milliseconds(50))
                    }
                    note("Import welcome dismissed inline")
                    // Type into the actual first responder without touching the pasteboard or starting a download.
                    let sample = "https://example.invalid/studio"
                    guard let editor = window.firstResponder as? NSTextView, editor.string.isEmpty else {
                        note("FAILED Get Started did not focus an empty editor")
                        throw CocoaError(.fileReadUnknown)
                    }
                    editor.insertText(sample, replacementRange: NSRange(location: 0, length: 0))
                    try await Task.sleep(for: .milliseconds(100))
                    guard workspace.downloads?.model.urlText == sample else {
                        note("FAILED Get Started did not send input to Discover")
                        throw CocoaError(.fileReadUnknown)
                    }
                    editor.insertText("", replacementRange: NSRange(location: 0, length: sample.utf16.count))
                    note("Import entry focused")
                }
                if room == .voice {
                    let obstruction = root.appending(path: "voice/VoiceData/library.json")
                    // Opening the library is asynchronous. Wait for a terminal
                    // state before checking the injected failure under load.
                    let openingDeadline = ContinuousClock.now + .seconds(10)
                    while workspace.voice?.libraryBlocked != true && workspace.voice?.libraryReady != true {
                        guard ContinuousClock.now < openingDeadline else { throw CocoaError(.fileReadUnknown) }
                        try await Task.sleep(for: .milliseconds(50))
                    }
                    guard workspace.voice?.libraryBlocked == true else { throw CocoaError(.fileReadCorruptFile) }
                    note("Voice blocked")
                    let limit = ContinuousClock.now + .seconds(5)
                    while FileManager.default.fileExists(atPath: obstruction.path) {
                        guard ContinuousClock.now < limit else { throw CocoaError(.fileWriteUnknown) }
                        try await Task.sleep(for: .milliseconds(50))
                    }
                    note(await checkAccessibility(press: "Try Again"))
                    while workspace.voice?.libraryReady != true {
                        guard ContinuousClock.now < limit else { throw CocoaError(.fileReadUnknown) }
                        try await Task.sleep(for: .milliseconds(50))
                    }
                    try await Task.sleep(for: .milliseconds(350))
                    note("Voice recovered")
                }
                if room == .wire {
                    workspace.news?.openOfflineFixture()
                    try await Task.sleep(for: .milliseconds(900))
                    note(await pressInspector(in: window))
                    try await Task.sleep(for: .milliseconds(300))
                }
                if room == .edit {
                    note(await checkAccessibility(editing: true))
                    note(await checkAccessibility(press: "Show Inspector"))
                    try await Task.sleep(for: .milliseconds(300))
                }
                if room == .capture {
                    try workspace.capture?.seedAccessibilityFixture(root)
                    try await Task.sleep(for: .milliseconds(400))
                    note(await checkAccessibility())
                    await workspace.transfer()
                    guard workspace.issue == room.guidance, workspace.room == room else { throw CocoaError(.fileReadUnknown) }
                    workspace.issue = nil
                    note("empty capture rejected")
                }
                note(await checkAccessibility(audit: room, photoSelected: room == .edit))
                try snapshot(room.rawValue)
                note("switch " + String(describing: t.duration(to: .now)))
                if room == .capture {
                    note(await checkAccessibility(pressRecent: true))
                    let limit = ContinuousClock.now + .seconds(5)
                    while workspace.room != .edit || workspace.transferring {
                        guard ContinuousClock.now < limit else { throw CocoaError(.fileReadUnknown) }
                        try await Task.sleep(for: .milliseconds(30))
                    }
                    guard workspace.issue == nil, workspace.editor.verifyReopen() else { throw CocoaError(.fileReadCorruptFile) }
                    note("AX pressed recent capture, transferred and reopened")
                }
            }
            guard workspace.room == .edit else { throw CocoaError(.fileReadUnknown) }
            note(await checkAccessibility(press: "Add Marker"))
            try await Task.sleep(for: .milliseconds(250))
            workspace.select(.capture)
            workspace.capture?.seedSavedImage(root.appendingPathComponent("empty.png"))
            await workspace.transfer()
            guard workspace.issue == nil, workspace.room == .edit, workspace.editor.verifyReopen(mediaCount: 4, markers: 1)
                else { throw CocoaError(.fileReadCorruptFile) }
            note("saved capture transferred and project reopened")
            // Only this isolated process simulates the Mac's light appearance.
            NSApp.appearance = NSAppearance(named: .aqua)
            func expectTheme(_ room: Room, _ expected: NSAppearance.Name) async throws {
                workspace.select(room)
                try await Task.sleep(for: .milliseconds(450))
                if window.frame.width < 1200 && (room != .voice || expected == .aqua) {
                    note("compact " + (await checkAccessibility(audit: room)))
                }
                let deadline = ContinuousClock.now + .seconds(2)
                while window.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) != expected,
                      ContinuousClock.now < deadline {
                    try await Task.sleep(for: .milliseconds(50))
                }
                let current = window.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua])
                // The declared appearance can change while the drawn content keeps the last room's.
                let problem = try appearanceProblem(in: window, dark: expected == .darkAqua, inspector: room == .wire)
                let matches = current == expected && workspace.room == room && NSApp.appearance?.name == .aqua
                    && problem == nil
                note((matches ? "" : "FAILED ") + "appearance \(room.rawValue) " +
                    "window=\(current?.rawValue ?? "unknown") app=\(NSApp.appearance?.name.rawValue ?? "system") " +
                    "drawn=\(problem ?? "ok")")
            }
            try await expectTheme(.edit, .darkAqua)
            UserDefaults.standard.set("Light", forKey: "appearance")
            window.setContentSize(NSSize(width: 1120, height: 660))
            try await expectTheme(.voice, .aqua)
            try snapshot("Voice-light-compact")
            UserDefaults.standard.set("Dark", forKey: "appearance")
            try await expectTheme(.voice, .darkAqua)
            guard let imports = workspace.downloads?.model else { throw CocoaError(.fileReadUnknown) }
            imports.theme = "dark"
            await imports.setSetting("theme", .string("dark"))
            try await expectTheme(.download, .darkAqua)
            try snapshot("Import-dark-compact")
            note(try await dragImportColumns(imports, in: window))
            for room in [Room.wire, .stream, .capture] {
                // Edit is dark by default. Every room that follows the Mac must recover from it.
                workspace.select(.edit)
                try await Task.sleep(for: .milliseconds(400))
                try await expectTheme(room, .aqua)
                try snapshot(room.rawValue + "-light-compact")
            }
            window.setContentSize(roomy)
            try await expectTheme(.edit, .darkAqua)
            let keys: [UInt16] = [18, 19, 20, 21, 23, 22]
            guard keys.count == Room.allCases.count else { throw CocoaError(.formatting) }
            for pass in 0..<8 {
                for (index, room) in Room.allCases.enumerated() {
                    if pass == 0 {
                        let text = String(index + 1)
                        guard let menu = NSApp.mainMenu?.item(withTitle: "Workspace")?.submenu,
                              let event = NSEvent.keyEvent(with: .keyDown, location: .zero,
                                modifierFlags: [.control, .option, .command], timestamp: ProcessInfo.processInfo.systemUptime,
                                windowNumber: window.windowNumber, context: nil, characters: text,
                                charactersIgnoringModifiers: text, isARepeat: false, keyCode: keys[index]),
                              menu.performKeyEquivalent(with: event) else {
                            note("FAILED shortcut \(text)")
                            throw CocoaError(.fileReadUnknown)
                        }
                        note("shortcut \(text) selected \(room.rawValue)")
                    } else if pass == 1 {
                        note(await checkAccessibility(press: room.rawValue))
                    } else {
                        workspace.select(room)
                    }
                    try await Task.sleep(for: .milliseconds(pass < 2 ? 450 : 140))
                    guard workspace.room == room, workspace.editor.projectID == id else { throw CocoaError(.fileReadUnknown) }
                }
            }
            workspace.select(.edit)
            try await Task.sleep(for: .milliseconds(650))
            note("quit state active=\(NSApp.isActive) modal=\(NSApp.modalWindow != nil) sheets=\(window.sheets.count)")
            note("finished " + String(describing: start.duration(to: .now)))
            NSApp.terminate(nil)
        } catch {
            note("FAILED " + error.localizedDescription)
            NSApp.terminate(nil)
        }
    }
}
#endif
