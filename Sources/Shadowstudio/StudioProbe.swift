#if DEBUG
import SwiftUI
import Foundation

/// Enabled only in the separately identified debug app, with an isolated test library.
@MainActor
enum StudioProbe {
    static func checkAccessibility() async -> String {
        let pid = getpid()
        let (labels, unlabeledButtons) = await Task.detached { () -> ([String], Int) in
            var labels: [String] = []
            var unlabeled = 0
            func text(_ element: AXUIElement, _ attribute: String) -> String? {
                var value: CFTypeRef?
                guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success,
                      let string = value as? String, !string.isEmpty else { return nil }
                return string
            }
            func walk(_ element: AXUIElement, _ depth: Int) {
                guard depth < 40 else { return }
                let label = text(element, kAXTitleAttribute) ?? text(element, kAXDescriptionAttribute)
                if let label { labels.append(label) }
                let role = text(element, kAXRoleAttribute)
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
        }.value
        let expected = ["Settings", "More options", "Capture Region", "Capture Window", "Capture Display",
                        "Recover", "Show unfinished files in Finder", "Open Screenshot 2026-12-15"]
        let missing = expected.filter { name in !labels.contains { $0.contains(name) } }
        return "AX labels=\(labels.count) missing=\(missing) unnamed buttons=\(unlabeledButtons)"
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
        do {
            let start = ContinuousClock.now
            try await Task.sleep(for: .milliseconds(400))
            guard let window = NSApp.windows.first(where: { $0.contentView != nil && $0.isVisible && $0.frame.width > 700 }),
                  let content = window.contentView else { throw CocoaError(.fileReadUnknown) }
            note("main window " + window.title)
            func snapshot(_ name: String) throws {
                content.layoutSubtreeIfNeeded()
                guard let bitmap = content.bitmapImageRepForCachingDisplay(in: content.bounds) else {
                    throw CocoaError(.fileWriteUnknown)
                }
                content.cacheDisplay(in: content.bounds, to: bitmap)
                try bitmap.representation(using: .png, properties: [:])?.write(to: root.appendingPathComponent(name + ".png"))
                note(name + " " + String(describing: content.bounds.size))
            }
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
            try await Task.sleep(for: .seconds(1))
            try snapshot("edit")
            NSApp.appearance = NSAppearance(named: .aqua)
            UserDefaults.standard.set("Light", forKey: "editorAppearance")
            window.setContentSize(NSSize(width: 1120, height: 660))
            try await Task.sleep(for: .milliseconds(550))
            try snapshot("compact")
            window.setContentSize(NSSize(width: 1410, height: 820))
            NSApp.appearance = NSAppearance(named: .darkAqua)
            UserDefaults.standard.set("Dark", forKey: "editorAppearance")
            let id = workspace.editor.projectID
            for room in [Room.download, .wire, .voice, .stream, .capture, .edit] {
                let t = ContinuousClock.now
                workspace.select(room)
                try await Task.sleep(for: .milliseconds(room == .download ? 3800 : 900))
                guard workspace.room == room, workspace.editor.projectID == id else { throw CocoaError(.fileReadUnknown) }
                if room == .capture {
                    workspace.capture?.seedAccessibilityFixture(root)
                    try await Task.sleep(for: .milliseconds(400))
                    note(await checkAccessibility())
                    await workspace.transfer()
                    guard workspace.issue == room.guidance, workspace.room == room else { throw CocoaError(.fileReadUnknown) }
                    workspace.issue = nil
                    note("empty capture rejected")
                }
                try snapshot(room.rawValue)
                note("switch " + String(describing: t.duration(to: .now)))
            }
            workspace.select(.capture)
            workspace.capture?.seedSavedImage(root.appendingPathComponent("empty.png"))
            await workspace.transfer()
            guard workspace.issue == nil, workspace.room == .edit, workspace.editor.verifyReopen()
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
