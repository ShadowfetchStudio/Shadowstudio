#if DEBUG
import AppKit
import SwiftUI
import StudioTestSupport
import Testing
@testable import Shadowstudio
@testable import WireShadows

/// Drives the shell's own room switching in a window made by this process. The window's declared
/// appearance is not enough: the pixels in the rail and the trailing column must agree with it.
@MainActor @Suite(.serialized) struct RoomAppearanceTests {
    init() { StudioTestSpace.useTestRooms(settings: AppPaths.bundleId) }

    @MainActor private struct Host {
        let space = Workspace()
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1410, height: 820),
                              styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)

        init() {
            window.isReleasedWhenClosed = false
            window.contentViewController = NSHostingController(rootView: StudioSurface(workspace: space))
            window.setFrame(NSRect(x: 0, y: 0, width: 1410, height: 820), display: true)
            window.orderFrontRegardless()
        }
    }

    /// Edit is dark by default. Wire and Capture follow the Mac.
    @Test(arguments: [Room.wire, .capture])
    func roomThatFollowsTheMacIsFullyLightAfterEdit(room: Room) async throws {
        _ = NSApplication.shared
        let prior = NSApp.appearance
        NSApp.appearance = NSAppearance(named: .aqua)
        let host = Host()
        defer {
            host.window.close()
            NSApp.appearance = prior
        }
        try await Task.sleep(for: .milliseconds(600))
        #expect(host.window.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua)
        host.space.select(room)
        if room == .wire { host.space.news?.openOfflineFixture() }
        for pause in [500, 1500] {
            try await Task.sleep(for: .milliseconds(pause))
            #expect(host.window.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .aqua)
            #expect(try StudioProbe.appearanceProblem(in: host.window, dark: false) == nil)
        }
        // Follow a live change in macOS both ways.
        for dark in [true, false] {
            NSApp.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            try await Task.sleep(for: .milliseconds(800))
            #expect(try StudioProbe.appearanceProblem(in: host.window, dark: dark) == nil)
        }
        host.space.select(.edit)
        try await Task.sleep(for: .milliseconds(500))
        #expect(host.window.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua)
    }
}
#endif
