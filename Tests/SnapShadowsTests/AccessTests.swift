import ScreenCaptureKit
import StudioKit
import StudioTestSupport
import SwiftUI
import XCTest
@testable import SnapShadows

/// Keyboard, VoiceOver and readable text in Capture, exercised on the product's own views.
@MainActor
final class AccessTests: XCTestCase {
    private func window(titled title: String) -> NSWindow? {
        NSApp.windows.first { $0.title == title && $0.isVisible }
    }

    private func saved(_ name: String, in folder: URL) throws -> CapturedMedia {
        let url = folder.appending(path: name)
        let bitmap = try XCTUnwrap(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 80, pixelsHigh: 50, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        try XCTUnwrap(bitmap.representation(using: .png, properties: [:])).write(to: url)
        return CapturedMedia(url: url, pixels: PixelSize(width: 80, height: 50), byteCount: 900, movie: nil)
    }

    /// The Delete key sends 0x7F, not the 0x08 of SwiftUI's `.delete`.
    private func commandDelete(_ window: NSWindow, repeated: Bool = false) throws -> NSEvent {
        try XCTUnwrap(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: .command,
            timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber, context: nil,
            characters: "\u{7F}", charactersIgnoringModifiers: "\u{7F}", isARepeat: repeated, keyCode: 51))
    }

    func testCommandDeleteAsksBeforeMovingThePreviewToTheTrash() async throws {
        _ = NSApplication.shared
        let folder = try TestFolder.make()
        defer { try? FileManager.default.removeItem(at: folder) }
        let media = try saved("Delete me.png", in: folder)
        let preview = PreviewWindow()
        preview.open(media, model: AppModel(defaults: MemoryPreferences()))
        defer { preview.close() }
        try await Task.sleep(for: .milliseconds(500))
        let window = try XCTUnwrap(window(titled: "Delete me.png"))
        XCTAssertEqual(window.frameAutosaveName, "", "The position would stay in the settings of Apple's test runner")

        // Text being edited keeps the key.
        let field = NSTextField(string: "Name")
        window.contentView?.addSubview(field)
        XCTAssertTrue(window.makeFirstResponder(field))
        XCTAssertTrue(window.firstResponder is NSText)
        XCTAssertFalse(window.performKeyEquivalent(with: try commandDelete(window)))
        try await Task.sleep(for: .milliseconds(300))
        XCTAssertNil(window.attachedSheet)
        window.makeFirstResponder(nil)
        field.removeFromSuperview()

        XCTAssertTrue(window.performKeyEquivalent(with: try commandDelete(window)))
        try await Task.sleep(for: .milliseconds(500))
        XCTAssertNotNil(window.attachedSheet, "⌘⌫ must open the confirmation")
        XCTAssertTrue(FileManager.default.fileExists(atPath: media.url.path))
        if let sheet = window.attachedSheet { window.endSheet(sheet) }
    }

    /// SS-106. The name is recorded here. Nothing is saved, whatever the app does.
    func testAWindowKeepsNoPositionDuringTests() {
        final class Recorder: NSWindow {
            var names: [String] = []
            override func setFrameAutosaveName(_ name: NSWindow.FrameAutosaveName) -> Bool {
                names.append(name)
                return true
            }
        }
        _ = NSApplication.shared
        let window = Recorder(contentRect: NSRect(x: 0, y: 0, width: 10, height: 10), styleMask: .titled, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.keepPosition(as: "Example")
        XCTAssertEqual(window.names, [])
    }

    func testCaptureCardWaitsForVoiceOver() async throws {
        _ = NSApplication.shared
        let folder = try TestFolder.make()
        defer { try? FileManager.default.removeItem(at: folder) }
        let media = try saved("Card.png", in: folder)
        for running in [false, true] {
            let card = QuickPreview(voiceOver: { running })
            card.show(media, model: AppModel(defaults: MemoryPreferences()), copied: false)
            XCTAssertTrue(card.isShown)
            XCTAssertEqual(card.closesByItself, !running)
            card.close(animated: false)
            XCTAssertFalse(card.isShown)
        }
    }

    func testEveryFinishedAndFailedCaptureIsAnnouncedOnce() async throws {
        _ = NSApplication.shared
        let folder = try TestFolder.make()
        defer { try? FileManager.default.removeItem(at: folder) }
        // The real coordinator and store save a picture made here, so this also runs in a release build.
        let target = ResolvedTarget(filter: SCContentFilter(), pixels: PixelSize(width: 80, height: 50))
        let capture = CaptureCoordinator(permissions: Allowed(), selector: ImmediateTarget(target), screenshot: SolidScreenshot())
        let delegate = AppDelegate(model: AppModel(defaults: MemoryPreferences(), capture: capture))
        var spoken: [String] = [], alerts: [String] = []
        delegate.announcer = StudioAnnouncer { spoken.append($0) }
        delegate.present = { alerts.append($0.messageText); return .alertSecondButtonReturn }
        let request = CaptureRequest(mode: .screenshot, target: .region, folder: folder)

        await withCheckedContinuation { finished in
            capture.completed = { _, _, _ in finished.resume() }
            XCTAssertTrue(capture.start(request))
        }
        XCTAssertTrue(delegate.model.preferences.folder.path.hasPrefix(StudioTestSpace.root.path + "/"), "The person's own captures")
        XCTAssertEqual(delegate.model.capture.latest?.url.deletingLastPathComponent().path, folder.path)
        delegate.didFinish(.success(try XCTUnwrap(delegate.model.capture.latest)), request: request, warning: nil)
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertEqual(spoken, ["Screenshot saved"])

        // A recording that stopped early has one result, not two.
        spoken = []
        delegate.didFinish(.success(try XCTUnwrap(delegate.model.capture.latest)), request: request, warning: "The disk is almost full.")
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertEqual(spoken, ["Recording stopped and saved"])

        spoken = []; alerts = []
        delegate.didFinish(.failure(CocoaError(.fileWriteUnknown)), request: request, warning: nil)
        XCTAssertEqual(alerts, ["Capture couldn’t finish"])
        XCTAssertEqual(spoken, ["Capture couldn’t finish"])

        // Cancelling is not a result.
        spoken = []
        delegate.didFinish(nil, request: request, warning: nil)
        XCTAssertEqual(spoken, [])
    }

    /// Each line of text is measured against its own background, from the pixels.
    func testSmallTextInCaptureIsReadable() async throws {
        _ = NSApplication.shared
        let folder = try TestFolder.make()
        defer { try? FileManager.default.removeItem(at: folder) }
        let model = AppModel(defaults: MemoryPreferences())
        let media = try saved("Shot.png", in: folder)
        model.unfinished = [folder.appending(path: "SnapShadows-\(UUID().uuidString).partial.mov")]
        for (name, scheme) in [(NSAppearance.Name.aqua, ColorScheme.light), (.darkAqua, .dark)] {
            let views: [(String, AnyView, ClosedRange<CGFloat>)] = [
                ("permission", AnyView(ScreenAccessCard(permissions: model.permissions).frame(width: 326)), 14...300),
                ("recovery", AnyView(UnfinishedNotice(model: model).frame(width: 326)), 34...150),
                ("details", AnyView(LatestCapture(model: model, media: media).frame(width: 326)), 34...180),
                ("shortcuts", AnyView(CaptureTargets(model: model).frame(width: 340)), 280...330)
            ]
            for (label, view, columns) in views {
                var ratios = try await contrast(view, appearance: name, scheme: scheme, columns: columns)
                // The permission card ends with native buttons, which the system colours.
                if label == "permission" { ratios.removeLast() }
                XCTAssertGreaterThanOrEqual(ratios.count, 2, label)
                for ratio in ratios { XCTAssertGreaterThanOrEqual(ratio, 4.5, "\(label) \(scheme) \(ratios)") }
            }
        }
    }

    /// The panels float over other apps, so what is behind them can be white on a dark Mac and black on a light one.
    /// Offscreen drawing leaves glass out, which is the strictest case: only a solid backing passes.
    func testFloatingPanelsReadOverAnyWindow() async throws {
        _ = NSApplication.shared
        let folder = try TestFolder.make()
        defer { try? FileManager.default.removeItem(at: folder) }
        let model = AppModel(defaults: MemoryPreferences())
        let media = try saved("Shot.png", in: folder)
        let card = QuickPreviewCard(state: QuickPreviewState(), model: model, media: media, close: {})
        let panels: [(String, AnyView, ClosedRange<CGFloat>, ClosedRange<CGFloat>)] = [
            ("name", AnyView(card), 6...264, 150...171),
            ("details", AnyView(card), 6...264, 171...188),
            ("countdown", AnyView(CountdownView(capture: model.capture)), 36...150, 8...48)
        ]
        for (name, scheme) in [(NSAppearance.Name.aqua, ColorScheme.light), (.darkAqua, .dark)] {
            for backdrop in [NSColor.white, .black] {
                for (label, view, columns, rows) in panels {
                    let ratios = try await contrast(view, appearance: name, scheme: scheme, columns: columns, rows: rows, over: backdrop)
                    let note = "\(label) \(scheme) over \(backdrop == .white ? "white" : "black") \(ratios)"
                    XCTAssertEqual(ratios.count, 1, note)
                    XCTAssertGreaterThanOrEqual(ratios.first ?? 0, 4.5, note)
                }
            }
        }
    }

    private func contrast(_ view: AnyView, appearance name: NSAppearance.Name, scheme: ColorScheme,
                          columns: ClosedRange<CGFloat>, rows area: ClosedRange<CGFloat>? = nil,
                          over backdrop: NSColor = .windowBackgroundColor) async throws -> [Double] {
        let host = NSHostingView(rootView: view.environment(\.colorScheme, scheme).environment(\.controlActiveState, .key)
            .background(Color(nsColor: backdrop)))
        let appearance = try XCTUnwrap(NSAppearance(named: name))
        host.appearance = appearance
        let size = host.fittingSize
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = appearance
        window.contentView = host
        defer { window.close() }
        host.frame = CGRect(origin: .zero, size: size)
        window.layoutIfNeeded()
        try await Task.sleep(for: .milliseconds(100))
        let width = Int(size.width) * 3, height = Int(size.height) * 3
        let bitmap = try XCTUnwrap(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        bitmap.size = size
        host.cacheDisplay(in: host.bounds, to: bitmap)
        func luminance(_ x: Int, _ y: Int) -> Double {
            guard let color = bitmap.colorAt(x: x, y: y) else { return 0 }
            func linear(_ part: CGFloat) -> Double { part <= 0.04045 ? part / 12.92 : pow((part + 0.055) / 1.055, 2.4) }
            return 0.2126 * linear(color.redComponent) + 0.7152 * linear(color.greenComponent) + 0.0722 * linear(color.blueComponent)
        }
        let range = Int(columns.lowerBound) * 3 ..< min(width, Int(columns.upperBound) * 3)
        var ratios: [Double] = [], best = 1.0, rows = 0
        let last = min(height, area.map { Int($0.upperBound) * 3 } ?? height) - 1
        for y in (area.map { Int($0.lowerBound) * 3 } ?? 0)...last {
            let line = range.map { luminance($0, y) }
            // The first column is always plain background.
            let paper = line[0]
            let ratio = line.map { (max($0, paper) + 0.05) / (min($0, paper) + 0.05) }.max() ?? 1
            if ratio > 1.3 { best = max(best, ratio); rows += 1 }
            if ratio <= 1.3 || y == last {
                // Hairlines and rounded corners are not text.
                if rows >= 15 { ratios.append(best) }
                best = 1; rows = 0
            }
        }
        return ratios
    }
}
