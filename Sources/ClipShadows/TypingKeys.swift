import AppKit
import SwiftUI

/// The Timeline menu uses plain letters, Space, Delete and the arrows. A menu command sees a key
/// before the focused view, so these keys must go to the text while someone is typing, and side arrows to a focused slider.
@MainActor
enum TypingKeys {
    /// True for keys that insert, delete or move by text. ⌥⌘ and ⌘ letter shortcuts stay with the menu.
    static func editsText(_ key: String, modifiers: NSEvent.ModifierFlags) -> Bool {
        let flags = modifiers.intersection([.command, .option, .control, .shift])
        guard let scalar = key.unicodeScalars.first, !flags.contains(.control) else { return false }
        switch Int(scalar.value) {
        case 0x08, 0x7F, NSLeftArrowFunctionKey, NSRightArrowFunctionKey: return !flags.isSuperset(of: [.command, .option])
        // Return, Tab, Escape and the function keys keep their usual meaning in fields and sheets.
        case ..<0x20, 0xF700...0xF8FF: return false
        default: return !flags.contains(.command)
        }
    }

    private static func isPlainSideArrow(_ event: NSEvent) -> Bool {
        [NSLeftArrowFunctionKey, NSRightArrowFunctionKey].contains { event.specialKey?.rawValue == $0 }
            && event.modifierFlags.isDisjoint(with: [.command, .option, .control, .shift])
    }

    /// Hands a key press to the text being edited in its window, or a plain left or right arrow to
    /// the focused slider. Returns false if the menu should have the key. A slider ignores arrows
    /// unless Keyboard Navigation is on, so without it they keep stepping the playhead.
    static func deliver(_ event: NSEvent, keyboardNavigation: Bool = NSApp.isFullKeyboardAccessEnabled) -> Bool {
        guard event.type == .keyDown else { return false }
        if keyboardNavigation, let slider = event.window?.firstResponder as? NSSlider, isPlainSideArrow(event) {
            slider.keyDown(with: event)
            return true
        }
        guard let text = event.window?.firstResponder as? NSTextView, text.isEditable,
              editsText(event.charactersIgnoringModifiers ?? "", modifiers: event.modifierFlags) else { return false }
        text.keyDown(with: event)
        return true
    }
}

/// Watches key presses while Edit is in front, in its window, sheets and popovers.
struct TypingKeyMonitor: NSViewRepresentable {
    let active: Bool

    func makeNSView(context: Context) -> NSView { NSView() }
    func updateNSView(_ view: NSView, context: Context) { context.coordinator.watch(active) }
    static func dismantleNSView(_ view: NSView, coordinator: Coordinator) { coordinator.watch(false) }
    func makeCoordinator() -> Coordinator { Coordinator() }

    @MainActor final class Coordinator {
        private var monitor: Any?

        func watch(_ active: Bool) {
            if active, monitor == nil {
                monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { TypingKeys.deliver($0) ? nil : $0 }
            } else if !active, let monitor {
                NSEvent.removeMonitor(monitor)
                self.monitor = nil
            }
        }
    }
}
