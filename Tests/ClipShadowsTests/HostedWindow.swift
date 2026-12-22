import AppKit
import ApplicationServices
import SwiftUI

/// A window that reports itself as key, so focus and key handling can run while the test process
/// stays in the background. It opens off screen and never becomes the user's active window.
@MainActor
final class HostedWindow: NSWindow {
    override var isKeyWindow: Bool { true }
    override var canBecomeKey: Bool { true }

    private static let launched: Void = {
        NSApplication.shared.setActivationPolicy(.accessory)
        NSApplication.shared.finishLaunching()
    }()

    static func show<V: View>(_ view: V, size: CGSize) async -> HostedWindow {
        _ = launched
        let window = HostedWindow(contentRect: CGRect(origin: CGPoint(x: -4000, y: -4000), size: size),
                                  styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: view)
        window.orderFrontRegardless()
        NotificationCenter.default.post(name: NSWindow.didBecomeKeyNotification, object: window)
        await window.settle()
        return window
    }

    /// Runs the main run loop so SwiftUI and AppKit finish their work, as the app would.
    func settle(_ seconds: Double = 0.3) async {
        let end = Date.now.addingTimeInterval(seconds)
        while Date.now < end {
            spin(0.02)
            await Task.yield()
        }
    }

    private func spin(_ seconds: Double) { RunLoop.main.run(until: .now.addingTimeInterval(seconds)) }

    func views<T: NSView>(_ type: T.Type) -> [T] {
        func visit(_ view: NSView) -> [T] { ((view as? T).map { [$0] } ?? []) + view.subviews.flatMap(visit) }
        return contentView.map(visit) ?? []
    }

    /// Built from a key code, so it carries the same characters as the physical key.
    static func keyDown(_ code: UInt16, _ modifiers: NSEvent.ModifierFlags, in window: NSWindow, repeats: Bool = false) -> NSEvent {
        let raw = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: true)!
        raw.flags = CGEventFlags(rawValue: UInt64(modifiers.rawValue))
        let key = NSEvent(cgEvent: raw)!
        return NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: key.modifierFlags,
                                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber, context: nil,
                                characters: key.characters ?? "", charactersIgnoringModifiers: key.charactersIgnoringModifiers ?? "",
                                isARepeat: repeats, keyCode: code)!
    }

    /// The first element of `role` as VoiceOver sees it. SwiftUI builds these elements only when
    /// they are read through the accessibility API.
    func accessibilityElement(_ role: String) -> AXUIElement? {
        func search(_ element: AXUIElement, _ depth: Int) -> AXUIElement? {
            guard depth < 40, let found = Self.read(element, kAXRoleAttribute) as? String, found != kAXMenuBarRole else { return nil }
            if found == role { return element }
            for child in Self.read(element, kAXChildrenAttribute) as? [AXUIElement] ?? [] {
                if let match = search(child, depth + 1) { return match }
            }
            return nil
        }
        return search(AXUIElementCreateApplication(getpid()), 0)
    }

    /// Performs an action as VoiceOver would. AppKit stops the current run loop when a process acts
    /// on its own elements, so run a nested one. Stopping the main loop would end the test process.
    func perform(_ action: String, on element: AXUIElement) -> AXError {
        pending = (element, action)
        result = .failure
        perform(#selector(performPending), with: nil, afterDelay: 0)
        spin(0.1)
        return result
    }

    private var pending: (element: AXUIElement, action: String)?
    private var result = AXError.failure
    @objc private func performPending() {
        if let pending { result = AXUIElementPerformAction(pending.element, pending.action as CFString) }
        pending = nil
    }

    static func read(_ element: AXUIElement, _ attribute: String) -> CFTypeRef? {
        var value: CFTypeRef?
        return AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success ? value : nil
    }
}
