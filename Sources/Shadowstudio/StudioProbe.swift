#if DEBUG
import SwiftUI
@preconcurrency import ScreenCaptureKit
import Foundation

/// Enabled only in the separately identified debug app, with an isolated test library.
@MainActor
enum StudioProbe {
    static func checkAccessibility(pressRecent: Bool = false, editing: Bool = false, press: String? = nil) async -> String {
        var control: AXUIElement?
        var recentAction: AXUIElement?
        let pid = getpid()
        // An in-process AX query is answered on the calling thread, and SwiftUI then updates its
        // view graph there. Walk on the main actor so the probe never drives SwiftUI off-main.
        let (labels, unlabeledButtons) = { () -> ([String], Int) in
            var labels: [String] = []
            var unlabeled = 0
            func text(_ element: AXUIElement, _ attribute: String) -> String? {
                var value: CFTypeRef?
                guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success,
                      let string = value as? String, !string.isEmpty else { return nil }
                return string
            }
            func walk(_ element: AXUIElement, _ depth: Int) {
                // The menu bar lists system items such as recent documents. Only check app windows.
                guard depth < 40, text(element, kAXRoleAttribute) != kAXMenuBarRole else { return }
                let label = text(element, kAXTitleAttribute) ?? text(element, kAXDescriptionAttribute)
                if let label { labels.append(label) }
                let role = text(element, kAXRoleAttribute)
                if let press, label == press, role == kAXButtonRole { control = element }
                if role == kAXButtonRole, label == "Add Screenshot 2026-12-15 at 01.00.00.png to Edit" {
                    recentAction = element
                }
                if [kAXButtonRole, kAXMenuButtonRole, kAXPopUpButtonRole].contains(role ?? ""), label == nil {
                    let subrole = text(element, kAXSubroleAttribute) ?? "none"
                    if !["AXCloseButton", "AXMinimizeButton", "AXZoomButton", "AXFullScreenButton"].contains(subrole) {
                        unlabeled += 1
                    }
                }
                var children: CFTypeRef?
                if AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &children) == .success,
                   let list = children as? [AXUIElement] { list.forEach { walk($0, depth + 1) } }
            }
            walk(AXUIElementCreateApplication(pid), 0)
            return (labels, unlabeled)
        }()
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

    private static func checkHelp(for room: Room, window: NSWindow) -> String {
        guard let help = NSApp.helpMenu else { return "FAILED missing Help menu" }
        // SwiftUI refreshes commands when tracking starts. Reading a closed menu can
        // still return the previous room's commands. Never choose a link in the probe.
        let close = Timer(timeInterval: 0.15, repeats: false) { _ in
            MainActor.assumeIsolated { NSApp.helpMenu?.cancelTracking() }
        }
        RunLoop.main.add(close, forMode: .eventTracking)
        help.popUp(positioning: nil, at: NSPoint(x: 70, y: 130), in: window.contentView)
        close.invalidate()
        let titles = help.items.filter { !$0.isHidden && !$0.isSeparatorItem }.map(\.title)
        let local: [Room: String] = [.download: "Show Activity Log", .voice: "Set Up Voice Engine…",
                                     .edit: "Edit Keyboard Shortcuts", .stream: "Keyboard Shortcuts"]
        let common = ["Shadow Studio Help", "Release Notes", "View Shadow Studio Releases", "Report a Problem"]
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
                      let count = Int(parts[1]) else { throw CocoaError(.fileReadUnknown) }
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

    static var started = false
    static func run(_ workspace: Workspace) async {
        let env = ProcessInfo.processInfo.environment
        guard !started, Bundle.main.bundleIdentifier == "studio.shadowfetch.shadowstudio.test",
              let path = env["STUDIO_PROBE"], env["CLIPSHADOWS_ROOT"] == path + "/edit",
              env["WIRESHADOWS_HOME"] == path + "/wire", env["VIDEOSHADOWS_HOME"] == path + "/imports",
              env["VOICESHADOWS_ROOT"] == path + "/voice" else { return }
        started = true
        let root = URL(fileURLWithPath: path, isDirectory: true)
        func note(_ text: String) {
            FileHandle.standardError.write(Data(("PROBE " + text + "\n").utf8))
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
            func snapshot(_ name: String) async throws {
                content.layoutSubtreeIfNeeded()
                // The view cache omits AVPlayer's surface. Capture only the window
                // owned by this disposable test process, never a screen or another app.
                let own = try await SCShareableContent.currentProcess
                guard let target = own.windows.first(where: { Int($0.windowID) == window.windowNumber }) else {
                    throw CocoaError(.fileReadUnknown)
                }
                let config = SCStreamConfiguration()
                config.width = Int(target.frame.width.rounded())
                config.height = Int(target.frame.height.rounded())
                config.ignoreShadowsSingleWindow = true
                config.showsCursor = false
                let image = try await SCScreenshotManager.captureImage(
                    contentFilter: SCContentFilter(desktopIndependentWindow: target), configuration: config)
                guard let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
                    throw CocoaError(.fileWriteUnknown)
                }
                try png.write(to: root.appendingPathComponent(name + ".png"))
                note(name + " " + String(describing: content.bounds.size))
            }
            NSApp.appearance = NSAppearance(named: .darkAqua)
            UserDefaults.standard.set("Dark", forKey: "editorAppearance")
            try await Task.sleep(for: .milliseconds(300))
            try await snapshot("empty")
            let files = ["test.mp4","sound.wav"].map { root.appendingPathComponent($0) }
            await workspace.editor.receive(files)
            workspace.editor.caption("Field Notes")
            guard workspace.editor.verifyFixture() else { throw CocoaError(.fileReadCorruptFile) }
            note("two sources and one caption")
            guard workspace.editor.flush() else { throw CocoaError(.fileWriteUnknown) }
            let played = try await workspace.editor.checkPlayback()
            note("preview advanced to \(played) seconds")
            try await snapshot("edit")
            NSApp.appearance = NSAppearance(named: .aqua)
            UserDefaults.standard.set("Light", forKey: "editorAppearance")
            window.setContentSize(NSSize(width: 1120, height: 660))
            try await Task.sleep(for: .milliseconds(550))
            try await snapshot("compact")
            window.setContentSize(NSSize(width: 1410, height: 820))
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
                    note(workspace.downloads?.model.showInspector == true ? "inspector independent" : "FAILED Import inherited Edit inspector")
                    for shown in [false, true] {
                        note(await checkAccessibility(press: "Inspector"))
                        try await Task.sleep(for: .milliseconds(450))
                        guard workspace.downloads?.model.showInspector == shown else {
                            throw CocoaError(.fileReadUnknown)
                        }
                    }
                    note("AX cycled Import inspector")
                }
                if room == .wire {
                    workspace.news?.openOfflineFixture()
                    try await Task.sleep(for: .milliseconds(900))
                    note(await checkAccessibility(press: "Inspector"))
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
                try await snapshot(room.rawValue)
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
            workspace.select(.capture)
            workspace.capture?.seedSavedImage(root.appendingPathComponent("empty.png"))
            await workspace.transfer()
            guard workspace.issue == nil, workspace.room == .edit, workspace.editor.verifyReopen(mediaCount: 4)
                else { throw CocoaError(.fileReadCorruptFile) }
            note("saved capture transferred and project reopened")
            for _ in 0..<8 {
                for room in [Room.edit, .wire, .voice, .capture, .stream, .download] {
                    workspace.select(room)
                    try await Task.sleep(for: .milliseconds(140))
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
