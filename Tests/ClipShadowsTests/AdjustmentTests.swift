import AppKit
import ApplicationServices
import SwiftUI
import Testing
@testable import ClipShadows

/// The slider row used across the inspector and in Find Silence. It must open quickly and still
/// move by one exact step from the keyboard and from VoiceOver.
@Suite(.serialized, .hangGuard)
@MainActor
struct AdjustmentTests {
    struct Control: Sendable, CustomTestStringConvertible {
        let name: String, range: ClosedRange<Double>, step: Double, start: Double
        var testDescription: String { name }
    }

    nonisolated static let controls = [
        Control(name: "Speed", range: 0.25...4, step: 0.05, start: 1),
        Control(name: "Rotation", range: -180...180, step: 1, start: 0),
        Control(name: "Warmth", range: 3500...9500, step: 50, start: 6500),
        Control(name: "Opacity", range: 0...1, step: 0.01, start: 0.5),
        Control(name: "Threshold", range: -60 ... -15, step: 1, start: -36),
        Control(name: "Min. pause", range: 0.25...3, step: 0.05, start: 0.55)
    ]

    private final class Model: ObservableObject {
        @Published var value: Double
        init(_ value: Double) { self.value = value }
    }

    private struct Row: View {
        @ObservedObject var model: Model
        let control: Control
        var body: some View {
            Adjustment(control.name, value: $model.value, range: control.range, reset: control.start, step: control.step)
                .padding().frame(width: 340)
        }
    }

    /// With an SDK 15 runner the slider is an AppKit control. With a newer one SwiftUI draws it.
    private func focusSlider(in window: HostedWindow) throws {
        if let slider = window.views(NSSlider.self).first {
            try #require(window.makeFirstResponder(slider))
            return
        }
        let proxy = try #require(window.views(NSView.self).first { String(describing: type(of: $0)).contains("KeyViewProxy") })
        try #require(window.makeFirstResponder(proxy))
    }

    /// An AppKit slider reads arrow keys only when Keyboard Navigation is on. Skip that check, which
    /// depends on the Mac, and pass the key on as the slider would.
    private func press(_ code: UInt16, in window: HostedWindow, repeats: Bool = false) {
        let event = HostedWindow.keyDown(code, [.function, .numericPad], in: window, repeats: repeats)
        guard let slider = window.firstResponder as? NSSlider else { window.sendEvent(event); return }
        // Taking an event from the queue would stop the test host, so report this one as current.
        guard let method = class_getInstanceMethod(NSApplication.self, #selector(getter: NSApplication.currentEvent)) else { return }
        let reported: @convention(block) (AnyObject) -> NSEvent? = { _ in event }
        let original = method_setImplementation(method, imp_implementationWithBlock(reported))
        defer { method_setImplementation(method, original) }
        slider.interpretKeyEvents([event])
    }

    @Test(arguments: controls) func arrowKeysMoveOneStep(_ control: Control) async throws {
        for (code, delta) in [(UInt16(123), -1.0), (124, 1), (125, -1), (126, 1)] {
            let model = Model(control.start)
            let window = await HostedWindow.show(Row(model: model, control: control), size: CGSize(width: 340, height: 60))
            defer { window.close() }
            try focusSlider(in: window)
            await window.settle(0.1)
            press(code, in: window)
            await window.settle(0.1)
            #expect(abs(model.value - (control.start + delta * control.step)) < 1e-9, "key \(code) moved to \(model.value)")
            press(code, in: window, repeats: true)
            await window.settle(0.1)
            #expect(abs(model.value - (control.start + 2 * delta * control.step)) < 1e-9, "a held key \(code) moved to \(model.value)")
        }
    }

    /// The shipped app has AppKit sliders. The Timeline menu used to take their left and right arrows.
    @Test func sideArrowsPassTheTimelineMenu() async throws {
        let control = Self.controls[1]
        let model = Model(control.start)
        let window = await HostedWindow.show(Row(model: model, control: control), size: CGSize(width: 340, height: 60))
        defer { window.close() }
        try focusSlider(in: window)
        await window.settle(0.1)
        var current: NSEvent?
        let event: @convention(block) (AnyObject) -> NSEvent? = { _ in current }
        let yes: @convention(block) (AnyObject) -> Bool = { _ in true }
        let front: @convention(block) (AnyObject) -> NSWindow? = { [weak window] _ in window }
        // The slider reads arrows in the key window, with Keyboard Navigation on.
        let changes: [(AnyClass, Selector, Any)] = [
            (NSApplication.self, #selector(getter: NSApplication.currentEvent), event),
            (NSApplication.self, #selector(getter: NSApplication.isFullKeyboardAccessEnabled), yes),
            (NSApplication.self, #selector(getter: NSApplication.keyWindow), front)
        ]
        let changed = changes.compactMap { owner, selector, block in
            class_getInstanceMethod(owner, selector).map { ($0, method_setImplementation($0, imp_implementationWithBlock(block))) }
        }
        defer { for (method, original) in changed { method_setImplementation(method, original) } }
        for (code, expected) in [(UInt16(124), 1.0), (124, 2), (123, 1)] {
            current = HostedWindow.keyDown(code, [.function, .numericPad], in: window)
            guard TypingKeys.deliver(try #require(current)) else {
                #expect(!(window.firstResponder is NSSlider), "SwiftUI draws the slider with a newer SDK")
                return
            }
            await window.settle(0.1)
            #expect(model.value == expected)
        }
    }

    @Test(arguments: controls) func voiceOverMovesOneStep(_ control: Control) async throws {
        let model = Model(control.start)
        let window = await HostedWindow.show(Row(model: model, control: control), size: CGSize(width: 340, height: 60))
        defer { window.close() }
        let slider = try #require(window.accessibilityElement(kAXSliderRole))
        #expect(HostedWindow.read(slider, kAXDescriptionAttribute) as? String == control.name)
        for (action, steps) in [(kAXIncrementAction, 1.0), (kAXIncrementAction, 2), (kAXDecrementAction, 1), (kAXDecrementAction, 0), (kAXDecrementAction, -1)] {
            #expect(window.perform(action, on: slider) == .success)
            await window.settle(0.1)
            #expect(abs(model.value - (control.start + steps * control.step)) < 1e-9, "\(action) moved to \(model.value)")
        }
    }

    @Test func stepsStopAtTheEnds() async throws {
        let control = Self.controls[1]
        let model = Model(180)
        let window = await HostedWindow.show(Row(model: model, control: control), size: CGSize(width: 340, height: 60))
        defer { window.close() }
        try focusSlider(in: window)
        press(124, in: window)
        await window.settle(0.1)
        #expect(model.value == 180)
        let slider = try #require(window.accessibilityElement(kAXSliderRole))
        #expect(window.perform(kAXIncrementAction, on: slider) == .success)
        await window.settle(0.1)
        #expect(model.value == 180)
    }

    /// macOS builds one tick mark per step, and rebuilds them each time Edit is shown or hidden.
    @Test func slidersHaveNoTickMarks() throws {
        let sources = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: "Sources/ClipShadows/InspectorPane.swift")
        let text = try String(contentsOf: sources, encoding: .utf8)
        #expect(!text.contains("in: range, step: step"))
    }

    /// A held key or a drag sends many small changes. One Undo must take them all back.
    @Test func manySmallChangesAreOneUndo() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        editor.makeProject(Fixture.project())
        editor.selectClip(editor.project.clips[0].id)
        for degrees in 1...20 { editor.selectedClip?.transform.rotationDegrees = Double(degrees) }
        #expect(editor.selectedClip?.transform.rotationDegrees == 20)
        editor.undoManager.undo()
        #expect(editor.selectedClip?.transform.rotationDegrees == 0)
        #expect(!editor.undoManager.canUndo)
    }
}
