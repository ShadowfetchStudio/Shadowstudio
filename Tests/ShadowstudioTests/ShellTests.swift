#if DEBUG
import AppKit
import SwiftUI
import Testing
@testable import ClipShadows
@testable import Shadowstudio

@MainActor @Suite(.serialized) struct ShellTests {
    private func host(_ view: some View) -> NSWindow {
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1410, height: 820),
                              styleMask: [.titled, .resizable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentViewController = NSHostingController(rootView: view)
        window.orderFrontRegardless()
        return window
    }

    /// "Go Live" starts a public broadcast in Stream. Nothing else may use those words.
    @Test func editOffersStreamWithoutSayingGoLive() async throws {
        let space = Workspace()
        let window = host(StudioSurface(workspace: space))
        defer { window.close() }
        try await Task.sleep(for: .milliseconds(600))
        let labels = (window.toolbar?.items ?? []).map(\.label)
        #expect(labels.contains("Open Stream"), "\(labels)")
        #expect(!labels.contains("Go Live"))
    }

    @Test func captureSettingsOpenDirectly() async throws {
        _ = NSApplication.shared
        func captureSettings() -> NSWindow? {
            NSApp.windows.first { $0.isVisible && $0.toolbar?.identifier == "SnapShadows.Settings" }
        }
        let space = Workspace()
        var shared = 0
        space.showSettings { shared += 1 }
        #expect(shared == 1 && captureSettings() == nil)
        space.select(.capture)
        space.showSettings { shared += 1 }
        #expect(shared == 1)
        let window = try #require(captureSettings())
        #expect(window.title == "General")
        // Only one of the two windows is open at a time.
        space.select(.edit)
        space.showSettings { shared += 1 }
        #expect(shared == 2 && !window.isVisible)
    }

    @Test func sharedSettingsWindowClosesWhenTheRoomBecomesCapture() async throws {
        let space = Workspace()
        let window = host(StudioPreferences(workspace: space))
        defer { window.close() }
        try await Task.sleep(for: .milliseconds(200))
        #expect(window.isVisible)
        space.select(.capture)
        try await Task.sleep(for: .milliseconds(500))
        #expect(!window.isVisible, "Capture must never leave an empty Settings window")
    }

    @Test func wireHelpHasContentBeforeWireOpens() async throws {
        let space = Workspace()
        let window = host(space.wireGuide.frame(width: 800, height: 600))
        defer { window.close() }
        try await Task.sleep(for: .milliseconds(400))
        #expect(space.news == nil)
        let bitmap = try StudioProbe.render(window)
        var colors = Set<Int>()
        for x in stride(from: 0, to: bitmap.pixelsWide, by: 3) {
            for y in stride(from: 0, to: bitmap.pixelsHigh, by: 3) {
                if let color = bitmap.colorAt(x: x, y: y) { colors.insert(Int(color.brightnessComponent * 32)) }
            }
        }
        #expect(colors.count > 6, "An empty window has one colour")
    }
}
#endif
