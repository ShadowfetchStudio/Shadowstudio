import StudioKit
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
        let delegate = AppDelegate()
        var spoken: [String] = [], alerts: [String] = []
        delegate.announcer = StudioAnnouncer { spoken.append($0) }
        delegate.present = { alerts.append($0.messageText); return .alertSecondButtonReturn }
        let request = CaptureRequest(mode: .screenshot, target: .region, folder: folder)

        let media = try saved("Shot.png", in: folder)
        delegate.model.capture.seedSavedImage(media.url)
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

    private func contrast(_ view: AnyView, appearance name: NSAppearance.Name, scheme: ColorScheme,
                          columns: ClosedRange<CGFloat>) async throws -> [Double] {
        let host = NSHostingView(rootView: view.environment(\.colorScheme, scheme).environment(\.controlActiveState, .key)
            .background(Color(nsColor: .windowBackgroundColor)))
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
        for y in 0..<height {
            let line = range.map { luminance($0, y) }
            // The first column is always plain background.
            let paper = line[0]
            let ratio = line.map { (max($0, paper) + 0.05) / (min($0, paper) + 0.05) }.max() ?? 1
            if ratio > 1.3 { best = max(best, ratio); rows += 1 }
            if ratio <= 1.3 || y == height - 1 {
                // Hairlines and rounded corners are not text.
                if rows >= 15 { ratios.append(best) }
                best = 1; rows = 0
            }
        }
        return ratios
    }
}
