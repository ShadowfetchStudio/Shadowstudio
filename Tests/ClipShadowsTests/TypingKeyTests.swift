import AppKit
import ObjectiveC
import SwiftUI
import Testing
@testable import ClipShadows

/// The Timeline menu owns many keys that also edit text. While someone types, the text must win.
@Suite(.serialized, .hangGuard)
@MainActor
struct TypingKeyTests {
    struct Key: Sendable {
        let name: String, key: String, modifiers: NSEvent.ModifierFlags, code: UInt16
    }

    nonisolated static let keys = [
        Key(name: "Ripple Delete", key: "\u{7F}", modifiers: .command, code: 51),
        Key(name: "Delete Selection", key: "\u{7F}", modifiers: [], code: 51),
        Key(name: "Go to Start", key: "\u{F702}", modifiers: .command, code: 123),
        Key(name: "Go to End", key: "\u{F703}", modifiers: .command, code: 124),
        Key(name: "Previous Marker", key: "\u{F702}", modifiers: .option, code: 123),
        Key(name: "Next Marker", key: "\u{F703}", modifiers: .option, code: 124),
        Key(name: "Previous Frame", key: "\u{F702}", modifiers: [], code: 123),
        Key(name: "Next Frame", key: "\u{F703}", modifiers: [], code: 124),
        Key(name: "Play", key: " ", modifiers: [], code: 49),
        Key(name: "Play Backward", key: "j", modifiers: [], code: 38),
        Key(name: "Stop", key: "k", modifiers: [], code: 40),
        Key(name: "Play Forward", key: "l", modifiers: [], code: 37),
        Key(name: "Snapping", key: "n", modifiers: [], code: 45),
        Key(name: "Add Marker", key: "m", modifiers: [], code: 46),
        Key(name: "Name Marker", key: "M", modifiers: .shift, code: 46),
        Key(name: "Zoom to Fit", key: "Z", modifiers: .shift, code: 6),
        Key(name: "Set Range Start", key: "i", modifiers: [], code: 34),
        Key(name: "Set Range End", key: "o", modifiers: [], code: 31),
        Key(name: "Mark Clip Range", key: "x", modifiers: [], code: 7),
        Key(name: "Clear Range", key: "x", modifiers: .option, code: 7),
        Key(name: "Trim Start", key: "[", modifiers: .option, code: 33),
        Key(name: "Trim End", key: "]", modifiers: .option, code: 30)
    ]

    /// Stands in for the menu bar that SwiftUI builds from EditorCommands.
    @MainActor private final class Menu: NSObject {
        var log: [String] = []
        private var earlier: NSMenu?

        override init() {
            super.init()
            let main = NSMenu(), item = NSMenuItem(), timeline = NSMenu(title: "Timeline")
            timeline.autoenablesItems = false
            main.addItem(item)
            item.submenu = timeline
            let command = Key(name: "Add Caption", key: "t", modifiers: .command, code: 17)
            for key in TypingKeyTests.keys + [command] {
                let entry = NSMenuItem(title: key.name, action: #selector(fire(_:)), keyEquivalent: key.key)
                entry.keyEquivalentModifierMask = key.modifiers
                entry.target = self
                timeline.addItem(entry)
            }
            earlier = NSApplication.shared.mainMenu
            NSApplication.shared.mainMenu = main
        }

        @objc private func fire(_ item: NSMenuItem) { log.append(item.title) }
        func remove() { NSApplication.shared.mainMenu = earlier }

        /// Records the keys that reach `view` instead of editing: a background process has no input
        /// method, so its text never changes.
        func record(_ view: NSTextView, while body: () -> Void) {
            let original: AnyClass = object_getClass(view)!
            let name = "Recording\(UUID().uuidString.prefix(8))"
            let recorder: AnyClass = objc_allocateClassPair(original, name, 0)!
            let block: @convention(block) (NSTextView, NSEvent) -> Void = { [unowned self] _, _ in
                self.log.append("text")
            }
            class_addMethod(recorder, #selector(NSResponder.keyDown(with:)), imp_implementationWithBlock(block), "v@:@")
            objc_registerClassPair(recorder)
            object_setClass(view, recorder)
            defer { object_setClass(view, original) }
            body()
        }
    }

    private func event(_ key: Key, in window: NSWindow) -> NSEvent {
        let arrow = key.key.unicodeScalars.first!.value > 0xF000
        return HostedWindow.keyDown(key.code, key.modifiers.union(arrow ? [.function, .numericPad] : []), in: window)
    }

    @Test func typingKeysReachTheCaptionInsteadOfTheTimeline() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        editor.makeProject(Fixture.project())
        editor.seek(to: 4)
        editor.addManualCaption(text: "hello brave world")
        let window = await HostedWindow.show(ClipShadowsRootView().environmentObject(editor), size: CGSize(width: 1300, height: 850))
        defer { window.close() }
        await window.settle(0.6)
        let menu = Menu()
        defer { menu.remove() }
        let caption = try #require(window.views(NSTextView.self).first { $0.string == "hello brave world" })
        for key in Self.keys {
            menu.log = []
            window.makeFirstResponder(caption)
            menu.record(caption) { NSApplication.shared.sendEvent(event(key, in: window)) }
            #expect(menu.log == ["text"], "\(key.name) while typing: \(menu.log)")
        }
        // Commands that do not edit text keep working while typing.
        menu.log = []
        menu.record(caption) { NSApplication.shared.sendEvent(HostedWindow.keyDown(17, .command, in: window)) }
        #expect(menu.log == ["Add Caption"])

        // Outside text, every shortcut reaches the timeline as before.
        for key in Self.keys {
            menu.log = []
            window.makeFirstResponder(nil)
            menu.record(caption) { NSApplication.shared.sendEvent(event(key, in: window)) }
            #expect(menu.log == [key.name], "\(key.name) outside text: \(menu.log)")
        }
    }

    /// Fields in the inspector and library share the window's field editor.
    @Test func typingKeysReachNumberAndSearchFields() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        editor.makeProject(Fixture.project())
        editor.addManualCaption(text: "hello")
        let window = await HostedWindow.show(ClipShadowsRootView().environmentObject(editor), size: CGSize(width: 1300, height: 850))
        defer { window.close() }
        await window.settle(0.6)
        let menu = Menu()
        defer { menu.remove() }
        let fields = window.views(NSTextField.self).filter(\.isEditable)
        try #require(fields.count >= 3, "caption start, caption end and search")
        for field in fields {
            window.makeFirstResponder(field)
            let input = try #require(field.currentEditor() as? NSTextView)
            for key in Self.keys {
                menu.log = []
                menu.record(input) { NSApplication.shared.sendEvent(event(key, in: window)) }
                #expect(menu.log == ["text"], "\(key.name) in \(field.placeholderString ?? field.stringValue): \(menu.log)")
            }
        }
    }

    /// Previous Frame and Next Frame use the plain arrows. A focused slider needs them first.
    @Test func plainArrowsReachAFocusedSlider() async throws {
        let window = await HostedWindow.show(Color.clear, size: CGSize(width: 340, height: 60))
        defer { window.close() }
        final class Recorder: NSSlider {
            var codes: [UInt16] = []
            override func keyDown(with event: NSEvent) { codes.append(event.keyCode) }
        }
        let slider = Recorder(value: 0, minValue: -10, maxValue: 10, target: nil, action: nil)
        window.contentView?.addSubview(slider)
        func send(_ code: UInt16, _ modifiers: NSEvent.ModifierFlags = [], repeats: Bool = false) -> Bool {
            let arrow: NSEvent.ModifierFlags = code >= 123 ? [.function, .numericPad] : []
            return TypingKeys.deliver(HostedWindow.keyDown(code, modifiers.union(arrow), in: window, repeats: repeats), keyboardNavigation: true)
        }
        try #require(window.makeFirstResponder(slider))
        #expect(send(123) && send(124) && send(124, repeats: true))
        #expect(slider.codes == [123, 124, 124])
        // Marker, start, end and move commands, Space and letters stay with the menu.
        for flags in [NSEvent.ModifierFlags.option, .command, [.command, .option], .control, .shift] { #expect(!send(124, flags)) }
        for code in [UInt16(49), 38, 51] { #expect(!send(code)) }
        #expect(slider.codes.count == 3)
        // Without Keyboard Navigation a slider ignores arrows, so the playhead keeps them.
        #expect(!TypingKeys.deliver(HostedWindow.keyDown(124, [.function, .numericPad], in: window), keyboardNavigation: false))
        window.makeFirstResponder(nil)
        #expect(!send(123) && !send(124), "the playhead steps when no slider has focus")
    }

    /// Every menu shortcut without ⌘ would swallow typing unless it counts as a typing key.
    @Test func everyPlainMenuShortcutIsATypingKey() throws {
        let source = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: "Sources/ClipShadows/EditorCommands.swift")
        let text = try String(contentsOf: source, encoding: .utf8)
        let pattern = try Regex(#"keyboardShortcut\(("[^"]+"|\.\w+), modifiers: \[([^\]]*)\]\)"#)
        var checked = 0
        for match in text.matches(of: pattern) {
            let name = String(match.output[1].substring ?? ""), flags = String(match.output[2].substring ?? "")
            guard !flags.contains(".command") else { continue }
            let known = [".space": " ", ".leftArrow": "\u{F702}", ".rightArrow": "\u{F703}", ".delete": "\u{7F}"]
            let key = known[name] ?? name.trimmingCharacters(in: CharacterSet(charactersIn: "\""))
            let modifiers: NSEvent.ModifierFlags = flags.contains(".option") ? .option : flags.contains(".shift") ? .shift : []
            #expect(TypingKeys.editsText(key, modifiers: modifiers), "\(name) \(flags)")
            checked += 1
        }
        #expect(checked >= 18, "checked \(checked)")
    }

    @Test func confirmingAndMovingBetweenFieldsIsUnchanged() {
        for key in ["\r", "\t", "\u{1B}", "\u{F700}", "\u{F701}", "\u{F704}", ""] {
            #expect(!TypingKeys.editsText(key, modifiers: []))
        }
        for key in ["s", "z", "b", "1"] { #expect(!TypingKeys.editsText(key, modifiers: .command)) }
        #expect(!TypingKeys.editsText("\u{F702}", modifiers: [.command, .option]), "Move Clip Earlier stays with the menu")
        #expect(!TypingKeys.editsText("a", modifiers: .control))
    }
}
