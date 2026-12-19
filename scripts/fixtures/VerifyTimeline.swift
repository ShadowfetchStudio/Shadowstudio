// AppKit interaction fixture for the actual SwiftUI timeline. The synthetic
// app is prohibited from activating. All events stay in this process.
import AppKit
import SwiftUI
@testable import ClipShadows

private final class TimelineApp: NSApplication {
    override var isActive: Bool { true }
}

private final class TimelineWindow: NSWindow {
    override var isKeyWindow: Bool { true }
    override var isMainWindow: Bool { true }
    var pointer = NSPoint.zero
    override var mouseLocationOutsideOfEventStream: NSPoint { pointer }

    func send(_ type: NSEvent.EventType, at x: CGFloat, in scroll: NSScrollView) throws {
        let view = scroll.contentView
        pointer = view.convert(NSPoint(x: x, y: view.bounds.midY), to: nil)
        guard let event = NSEvent.mouseEvent(with: type, location: pointer, modifierFlags: [],
                                             timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: windowNumber,
                                             context: nil, eventNumber: 0, clickCount: 1, pressure: type == .leftMouseUp ? 0 : 1),
              event.window === self else { throw CocoaError(.userCancelled) }
        NSApp.postEvent(event, atStart: false)
    }

    func gesture(in scroll: NSScrollView, x: CGFloat, delta: CGFloat = 0) async throws {
        try send(.leftMouseDown, at: x, in: scroll)
        try await Task.sleep(for: .milliseconds(30))
        if delta != 0 {
            for fraction in [0.5, 1.0] {
                try send(.leftMouseDragged, at: x + delta * fraction, in: scroll)
                try await Task.sleep(for: .milliseconds(40))
            }
        }
        try send(.leftMouseUp, at: x + delta, in: scroll)
        try await Task.sleep(for: .milliseconds(150))
    }
}

@main @MainActor
private struct VerifyTimeline {
    static func main() {
        _ = TimelineApp.shared
        NSApp.setActivationPolicy(.prohibited)
        Task { @MainActor in
            do { try await run(); exit(0) }
            catch { print("Timeline check failed", error); exit(1) }
        }
        NSApp.run()
    }

    static func findScroll(in view: NSView) -> NSScrollView? {
        if let scroll = view as? NSScrollView, (scroll.documentView?.bounds.width ?? 0) > 1500 { return scroll }
        for child in view.subviews {
            if let scroll = findScroll(in: child) { return scroll }
        }
        return nil
    }

    static func checkThumbnail(in host: NSView, scroll: NSScrollView, x: CGFloat, red: Bool) async throws {
        let view = scroll.contentView
        let area = host.convert(view.bounds, from: view).integral
        guard let bitmap = host.bitmapImageRepForCachingDisplay(in: area) else { throw CocoaError(.fileReadUnknown) }
        let local = host.convert(NSPoint(x: x, y: view.bounds.midY), from: view)
        let column = Int((local.x - area.minX) * CGFloat(bitmap.pixelsWide) / area.width)
        guard (0..<bitmap.pixelsWide).contains(column) else { throw EditorError("Thumbnail outside viewport") }
        let deadline = ContinuousClock.now + .seconds(2)
        repeat {
            host.cacheDisplay(in: area, to: bitmap)
            if let color = bitmap.colorAt(x: column, y: bitmap.pixelsHigh / 2)?.usingColorSpace(.sRGB) {
                let difference = color.redComponent - color.blueComponent
                if abs(difference) > 0.65 {
                    guard (difference > 0) == red else { throw EditorError("Thumbnail from another clip") }
                    return
                }
            }
            try await Task.sleep(for: .milliseconds(50))
        } while ContinuousClock.now < deadline
        throw EditorError("Missing thumbnail at \(x)")
    }

    static func run() async throws {
        guard CommandLine.arguments.count == 2 else { throw CocoaError(.fileReadNoSuchFile) }
        let base = URL(fileURLWithPath: CommandLine.arguments[1])
        let editor = EditorStore(root: base.appending(path: "Edit"), previewEnabled: false)
        try FileManager.default.createDirectory(at: editor.mediaDir, withIntermediateDirectories: true)
        var project = ClipProject()
        for name in ["red", "blue"] {
            let file = name + ".mov"
            try FileManager.default.copyItem(at: base.appending(path: file), to: editor.mediaDir.appending(path: file))
            project.mediaPool.append(MediaAsset(id: UUID(), name: name, relativePath: file, kind: .video,
                                                duration: 10, width: 320, height: 180, fps: 30, hasAudio: false, addedAt: .now))
        }
        for i in 0..<180 {
            let asset = project.mediaPool[i % 2]
            project.clips.append(TimelineClip(id: UUID(), mediaId: asset.id, name: "Shot \(i)", track: .videoMain,
                                              timelineStart: Double(i * 6), sourceStart: 2, sourceEnd: 7))
        }
        editor.makeProject(project)
        editor.snapping = false
        let window = TimelineWindow(contentRect: CGRect(x: 0, y: 0, width: 1040, height: 300),
                                    styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.alphaValue = 0
        window.acceptsMouseMovedEvents = true
        window.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: MultiTrackTimelineView().environmentObject(editor))
        window.contentView = host
        window.orderFrontRegardless()
        defer { window.close() }
        host.layoutSubtreeIfNeeded()
        try await Task.sleep(for: .milliseconds(300))
        for zoom in [48.0, 8.0, 2.0] {
            editor.setZoom(zoom)
            try await Task.sleep(for: .milliseconds(300))
            guard let scroll = findScroll(in: host) else { throw CocoaError(.fileReadUnknown) }
            // An initial click in the gap puts the timeline in edit focus.
            try await window.gesture(in: scroll, x: 5.5 * zoom)
            for i in [0, 11, 4, 83, 122, 17, 0] {
                let clip = project.clips[i]
                editor.selectClip(nil)
                editor.seek(to: clip.timelineStart + 2)
                host.layoutSubtreeIfNeeded()
                try await Task.sleep(for: .milliseconds(250))
                let time = clip.timelineStart + 2.5
                let x = time * zoom
                try await window.gesture(in: scroll, x: x)
                guard editor.selectedClipId == clip.id, editor.playhead == time else {
                    throw EditorError("At \(zoom) pt/s, expected \(clip.name) at \(time), got \(editor.selectedClip?.name ?? "none") at \(editor.playhead)")
                }
                print("Selected", clip.name, "at", time, "zoom", zoom)
                guard zoom == 48 else { continue }
                try await checkThumbnail(in: host, scroll: scroll, x: clip.timelineStart * zoom + 30,
                                         red: i.isMultiple(of: 2))
                let edge = (clip.timelineEnd * zoom) - 4
                try await window.gesture(in: scroll, x: edge, delta: -zoom)
                guard editor.selectedClipId == clip.id, editor.selectedClip?.timelineDuration == 4 else {
                    throw EditorError("Wrong trim on \(clip.name)")
                }
                editor.undoManager.undo()
                guard editor.project.clips == project.clips else { throw EditorError("Trim undo changed the project") }
                try await Task.sleep(for: .milliseconds(100))
                try await window.gesture(in: scroll, x: x, delta: zoom / 2)
                guard editor.selectedClipId == clip.id, editor.selectedClip?.timelineStart == clip.timelineStart + 0.5
                else { throw EditorError("Wrong move on \(clip.name)") }
                editor.undoManager.undo()
                guard editor.project.clips == project.clips else { throw EditorError("Move undo changed the project") }
            }
        }
        print("Passed 21 selections, 7 thumbnails, 7 trims, 7 moves and 14 undos")
    }
}
