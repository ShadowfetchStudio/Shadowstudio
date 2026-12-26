#if DEBUG
import AppKit
import SwiftUI
import StudioTestSupport
import Testing
@testable import ClipShadows
@testable import Shadowstudio
@testable import WireShadows

@MainActor @Suite(.serialized) struct ShellTests {
    init() { StudioTestSpace.useTestRooms(settings: AppPaths.bundleId) }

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
        #expect(window.frameAutosaveName.isEmpty, "The position would stay in the settings of Apple's test runner")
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

    @Test func supportReportCoversEveryRoomAndHidesPrivateText() throws {
        let space = Workspace()
        let secret = "https://example.invalid/private/path?token=not-a-real-value"
        space.issue = "Couldn’t save “Birthday Surprise.mov” to /Volumes/Secret Drive/Clips. \(secret)"
        space.support.add(.stream, "The connection failed. Error -1009 key=abcd-not-real-1234 rtmp://live.example.invalid/app")
        space.support.add(.voice, "Couldn't open Interview with Morgan.wav for morgan@example.invalid")
        space.support.add(.wire, "Request failed: Bearer not.a.real.credential HTTP 403")
        space.support.add(.capture, "Capture couldn’t finish. \"Unfinished quote Morgan")
        let report = SupportReport.text(workspace: space)
        for hidden in ["example", "Birthday", "Surprise", "Secret", "Volumes", "token", "real", "abcd", "rtmp", "Morgan",
                        "morgan", "Bearer", "Interview", "://", "@", NSUserName(), NSHomeDirectory(), space.editor.name] {
            #expect(!report.contains(hidden), "\(hidden) in \(report)")
        }
        for room in Room.allCases { #expect(report.contains("\n\(room.rawValue)")) }
        for useful in ["Version ", "macOS ", "Couldn’t save [hidden]", "The connection failed. Error -1009", "HTTP 403",
                       "Import: not opened", "Edit (in front): ready", "Capture: Capture couldn’t finish."] {
            #expect(report.contains(useful), "\(useful) missing from \(report)")
        }
        // Making a report opens no room.
        #expect(space.news == nil && space.voice == nil && space.broadcast == nil && space.downloads == nil && space.capture == nil)
    }

    @Test func reportWarnsAboutOrdinaryWordsThatCanRemainInNames() throws {
        let space = Workspace()
        space.support.add(.edit, "Couldn’t save New Project or “Private Sentinel”.")
        let file = StudioTestSpace.root.appending(path: "report-\(UUID()).txt")
        defer { try? FileManager.default.removeItem(at: file) }
        try SupportReport.write(SupportReport.text(workspace: space), to: file)
        let report = try String(contentsOf: file, encoding: .utf8)
        #expect(report.contains("New Project"))
        #expect(!report.contains("Private Sentinel"))
        #expect(report.contains("Names made of ordinary words may remain."))
        #expect(report.contains("Review this report and remove private details before sharing."))
        #expect(SupportReport.masked("“New Project”") == SupportReport.hidden)
    }

    @Test func supportReportIsWrittenOnlyToTheChosenFile() throws {
        let folder = StudioTestSpace.root.appending(path: "support-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appending(path: "Report.txt")
        try SupportReport.write("One\n", to: file)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == ["Report.txt"])
        #expect(try String(contentsOf: file, encoding: .utf8) == "One\n")
    }

    @Test func supportLogIsBoundedAndSkipsRepeats() {
        let log = SupportLog()
        for _ in 0..<3 { log.add(.edit, "Preview failed.") }
        #expect(log.entries[.edit]?.count == 1)
        for number in 0..<60 { log.add(.edit, "Export failed. Error \(number)") }
        #expect(log.entries[.edit]?.count == SupportLog.limit)
        #expect(log.entries[.edit]?.last?.text == "Export failed. Error 59")
    }

    /// A banner in a room reaches the report even though it disappears from the screen.
    @Test func roomBannersReachTheReport() async throws {
        let space = Workspace()
        space.editor.store.errorBanner = "Preview failed. Birthday"
        try await Task.sleep(for: .milliseconds(50))
        #expect(space.support.entries[.edit]?.last?.text == "Preview failed. [hidden]")
    }
}
#endif
