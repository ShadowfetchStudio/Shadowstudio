// AppKit interaction fixture for the actual SwiftUI timeline. The synthetic
// app is prohibited from activating. All events stay in this process.
import AppKit
import AVFoundation
import AVKit
import SwiftUI
@testable import ClipShadows

private final class TimelineApp: NSApplication {
    override var isActive: Bool { true }
}

private final class TimelineWindow: NSWindow {
    override var isKeyWindow: Bool { true }
    override var isMainWindow: Bool { true }
    var captionLane = false
    var pointer = NSPoint.zero
    override var mouseLocationOutsideOfEventStream: NSPoint { pointer }

    private func event(_ type: NSEvent.EventType, at x: CGFloat, in scroll: NSScrollView) throws -> NSEvent {
        let view = scroll.contentView
        // Caption centers sit below the 26-point ruler, above the video tracks.
        let fromTop = 26 + (view.bounds.height - 26) * 0.39 / 5.45
        let captionY = view.isFlipped ? view.bounds.minY + fromTop : view.bounds.maxY - fromTop
        pointer = view.convert(NSPoint(x: x, y: captionLane ? captionY : view.bounds.midY), to: nil)
        guard let event = NSEvent.mouseEvent(with: type, location: pointer, modifierFlags: [],
                                             timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: windowNumber,
                                             context: nil, eventNumber: 0, clickCount: 1, pressure: type == .leftMouseUp ? 0 : 1),
              event.window === self else { throw CocoaError(.userCancelled) }
        return event
    }

    func send(_ type: NSEvent.EventType, at x: CGFloat, in scroll: NSScrollView) throws {
        NSApp.postEvent(try event(type, at: x, in: scroll), atStart: false)
    }

    func menu(at x: CGFloat, in scroll: NSScrollView) throws -> NSMenu {
        let click = try event(.rightMouseDown, at: x, in: scroll)
        var hit = contentView?.hitTest(pointer)
        while let view = hit {
            if let menu = view.menu(for: click) {
                menu.update()
                return menu
            }
            hit = view.superview
        }
        throw EditorError("Missing timeline menu at \(x)")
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

    private static func button(named label: String, in element: AXUIElement, depth: Int = 0) -> AXUIElement? {
        guard depth < 25 else { return nil }
        func attribute(_ key: String) -> CFTypeRef? {
            var result: CFTypeRef?
            guard AXUIElementCopyAttributeValue(element, key as CFString, &result) == .success else { return nil }
            return result
        }
        let role = attribute(kAXRoleAttribute) as? String
        guard role != kAXMenuBarRole else { return nil }
        if role == kAXButtonRole,
           attribute(kAXTitleAttribute) as? String == label || attribute(kAXDescriptionAttribute) as? String == label {
            return element
        }
        for child in attribute(kAXChildrenAttribute) as? [AXUIElement] ?? [] {
            if let result = button(named: label, in: child, depth: depth + 1) { return result }
        }
        return nil
    }

    static func press(_ label: String, retained: AXUIElement? = nil, selected: () -> Bool) async throws {
        let app = AXUIElementCreateApplication(getpid())
        let deadline = ContinuousClock.now + .seconds(2)
        var target = retained ?? button(named: label, in: app)
        while target == nil && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(40))
            target = button(named: label, in: app)
        }
        var actions: CFArray?
        guard let target, AXUIElementCopyActionNames(target, &actions) == .success,
              let names = actions as? [String], names.contains(kAXPressAction), names.contains(kAXShowMenuAction),
              AXUIElementPerformAction(target, kAXPressAction as CFString) == .success else {
            throw EditorError("Missing accessible button, Press or Show Menu for \(label)")
        }
        // Press can cause SwiftUI to replace the button. Check the new
        // accessibility tree as well as the editor's own selection.
        func reflectsSelection() -> Bool {
            guard selected(), let current = button(named: label, in: app) else { return false }
            var state: CFTypeRef?
            var help: CFTypeRef?
            return AXUIElementCopyAttributeValue(current, kAXSelectedAttribute as CFString, &state) == .success
                && state as? Bool == true
                && AXUIElementCopyAttributeValue(current, kAXHelpAttribute as CFString, &help) == .success
                && (help as? String)?.isEmpty == false
        }
        let end = ContinuousClock.now + .seconds(1)
        while !reflectsSelection() && ContinuousClock.now < end {
            try await Task.sleep(for: .milliseconds(20))
        }
        guard reflectsSelection() else {
            throw EditorError("Missing help or incorrect accessible selection after pressing \(label)")
        }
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

    /// Let both the real editor and AVPlayer settle at the last of 121
    /// requests. A correct clock alone cannot detect a stale picture.
    private static func exerciseViewer(_ editor: EditorStore, seconds: Int) async throws {
        editor.player.isMuted = true
        let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 1040, height: 620),
                              styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.alphaValue = 0
        window.ignoresMouseEvents = true
        window.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: ClipShadowsRootView().environmentObject(editor))
        window.contentView = host
        window.orderFrontRegardless()
        defer { window.close() }
        host.layoutSubtreeIfNeeded()
        await editor.rebuildTask?.value
        guard let item = editor.player.currentItem else { throw EditorError(editor.errorBanner ?? "No preview") }
        let format = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        let output = AVPlayerItemVideoOutput(pixelBufferAttributes: format)
        item.add(output)
        defer { item.remove(output) }

        // An item can decode correctly even if the editor has lost its
        // player view. Check the actual monitor in our own hidden window.
        func monitor(in view: NSView) -> AVPlayerView? {
            if let playerView = view as? AVPlayerView, playerView.player === editor.player {
                return playerView
            }
            for child in view.subviews {
                if let playerView = monitor(in: child) { return playerView }
            }
            return nil
        }

        func monitorReady() -> Bool {
            guard let monitor = monitor(in: host), monitor.window === window,
                  !monitor.isHiddenOrHasHiddenAncestor, !monitor.visibleRect.isEmpty else { return false }
            return monitor.isReadyForDisplay
        }

        func matches(_ target: CMTime, red: Bool) throws -> Bool {
            guard monitorReady(), abs(editor.player.currentTime().seconds - target.seconds) < 0.01,
                  output.hasNewPixelBuffer(forItemTime: target) else { return false }
            if #available(macOS 26, *) {
                let (buffer, pts) = output.pixelBufferAndDisplayTime(forItemTime: target)
                guard let buffer, abs(pts.seconds - target.seconds) <= 1.0 / 30 else { return false }
                return try buffer.withUnsafeBuffer { try check($0, target, red) }
            }
            var pts = CMTime.invalid
            guard let picture = output.copyPixelBuffer(forItemTime: target, itemTimeForDisplay: &pts),
                  abs(pts.seconds - target.seconds) <= 1.0 / 30 else { return false }
            return try check(picture, target, red)
        }

        func check(_ picture: CVPixelBuffer, _ target: CMTime, _ red: Bool) throws -> Bool {
            guard CVPixelBufferGetPixelFormatType(picture) == kCVPixelFormatType_32BGRA,
                  CVPixelBufferLockBaseAddress(picture, .readOnly) == kCVReturnSuccess else {
                throw EditorError("Cannot read preview at \(target.seconds)")
            }
            defer { CVPixelBufferUnlockBaseAddress(picture, .readOnly) }
            guard let data = CVPixelBufferGetBaseAddress(picture) else { throw EditorError("Empty preview") }
            let offset = CVPixelBufferGetBytesPerRow(picture) * (CVPixelBufferGetHeight(picture) / 2)
                + 4 * (CVPixelBufferGetWidth(picture) / 2)
            let pixel = data.advanced(by: offset).assumingMemoryBound(to: UInt8.self)
            let difference = Int(pixel[2]) - Int(pixel[0])
            guard abs(difference) > 160, (difference > 0) == red else {
                throw EditorError("Wrong preview color at \(target.seconds), red minus blue \(difference)")
            }
            return true
        }

        let scales = [48.0, 8.0, 2.0, 1.0]
        let count = editor.project.clips.count
        let end = ContinuousClock.now + .seconds(seconds)
        let rapid = ProcessInfo.processInfo.environment["CS_VIEWER_RAPID"] == "1"
        var cycle = 0
        while .now < end {
            // Cycle 44 of the original soak lost the final seek. Repeat
            // that exact transition while the zoom can still be in flight.
            let step = rapid && cycle < 32 ? 42 + cycle % 2 : cycle
            let zoom = scales[step % scales.count]
            editor.setZoom(zoom)
            if cycle == 0 { host.layoutSubtreeIfNeeded() }
            try await Task.sleep(for: .milliseconds(rapid && cycle > 0 ? 5 : 200))
            guard let scroll = findScroll(in: host) else { throw EditorError("Missing timeline") }
            let index = (487 * step + 27) % count
            let target = CMTime(seconds: editor.project.clips[index].timelineStart + 2, preferredTimescale: 30)
            let start = ContinuousClock.now
            for slot in 0..<120 {
                editor.seek(to: editor.project.clips[(slot * 37 + step) % count].timelineStart + 1)
            }
            editor.seek(to: target.seconds)
            host.layoutSubtreeIfNeeded()
            while try !matches(target, red: index.isMultiple(of: 2)) {
                if let error = editor.errorBanner { throw EditorError(error) }
                guard ContinuousClock.now - start < .seconds(8) else {
                    if !monitorReady() { throw EditorError("Project preview unavailable at \(target.seconds)") }
                    throw EditorError("Missing decoded frame at \(target.seconds)")
                }
                try await Task.sleep(for: .milliseconds(5))
            }
            let visible = scroll.documentVisibleRect
            let x = target.seconds * zoom
            guard editor.playhead == target.seconds, visible.minX - 0.5 <= x, x <= visible.maxX + 0.5 else {
                throw EditorError("Frame \(x) outside timeline \(visible) at \(zoom) pt/s")
            }
            cycle += 1
            print("Viewer", cycle, "zoom", zoom, "cut", index, "picture", ContinuousClock.now - start)
            let interval: Duration = rapid ? .milliseconds(80) : .seconds(5)
            try await Task.sleep(until: min(end, start + interval), clock: .continuous)
        }
        print("Passed", cycle, "viewer bursts across", count, "cuts")
    }

    static func run() async throws {
        guard CommandLine.arguments.count == 2 else { throw CocoaError(.fileReadNoSuchFile) }
        let base = URL(fileURLWithPath: CommandLine.arguments[1])
        let duration = ProcessInfo.processInfo.environment["CS_VIEWER_SECONDS"]
        let seconds = Int(duration ?? "0") ?? -1
        guard duration == nil || (1...28_800).contains(seconds) else {
            throw EditorError("CS_VIEWER_SECONDS must be between 1 and 28800")
        }
        let editor = EditorStore(root: base.appending(path: "Edit"), previewEnabled: seconds > 0)
        try FileManager.default.createDirectory(at: editor.mediaDir, withIntermediateDirectories: true)
        var project = ClipProject()
        for name in ["red", "blue"] {
            let file = name + ".mov"
            try FileManager.default.copyItem(at: base.appending(path: file), to: editor.mediaDir.appending(path: file))
            project.mediaPool.append(MediaAsset(id: UUID(), name: name, relativePath: file, kind: .video,
                                                duration: 10, width: 320, height: 180, fps: 30, hasAudio: false, addedAt: .now))
        }
        for i in 0..<(seconds > 0 ? 1000 : 180) {
            let asset = project.mediaPool[i % 2]
            project.clips.append(TimelineClip(id: UUID(), mediaId: asset.id, name: "Shot \(i)", track: .videoMain,
                                              timelineStart: Double(i * 8), sourceStart: 2, sourceEnd: 7))
        }
        if seconds == 0 || ProcessInfo.processInfo.environment["CS_TIMELINE_CAPTIONS"] == "1" {
            project.captions = project.clips.map {
                CaptionCue(id: UUID(), text: "Caption for " + $0.name, startTime: $0.timelineStart + 0.5,
                           endTime: $0.timelineEnd - 0.5, linkedClipID: $0.id)
            }
        }
        editor.makeProject(project)
        if seconds > 0 {
            guard editor.project.id == project.id, editor.project.clips == project.clips,
                  editor.project.captions == project.captions else {
                throw EditorError(editor.errorBanner ?? "The viewer project failed to open intact")
            }
            print("Viewer workload", project.clips.count, "cuts", project.captions.count, "captions")
            try await exerciseViewer(editor, seconds: seconds)
            return
        }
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
            if zoom <= 8 {
                try await keepAccessibleTargetsWhilePanning(editor, project, zoom, scroll)
            }
            for i in [0, 11, 4, 83, 122, 17, 0] {
                let clip = project.clips[i]
                editor.selectClip(nil)
                editor.seek(to: clip.timelineStart + 2)
                host.layoutSubtreeIfNeeded()
                try await Task.sleep(for: .milliseconds(250))
                let clock = editor.clock(clip.timelineStart)
                try await press("Video, \(clip.name), \(clock), \(clip.timelineDuration.durationText)") {
                    editor.selectedClipId == clip.id && editor.playhead == clip.timelineStart
                }
                editor.selectClip(nil)
                try await Task.sleep(for: .milliseconds(90))
                let time = clip.timelineStart + 2.5
                let x = time * zoom
                try await window.gesture(in: scroll, x: x)
                guard editor.selectedClipId == clip.id, editor.playhead == time else {
                    throw EditorError("At \(zoom) pt/s, expected \(clip.name) at \(time), got \(editor.selectedClip?.name ?? "none") at \(editor.playhead)")
                }
                print("Selected", clip.name, "at", time, "zoom", zoom)
                if zoom == 48 {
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
                }
                let move = zoom == 48 ? 0.5 : 2.5
                try await window.gesture(in: scroll, x: x, delta: zoom * move)
                guard editor.selectedClipId == clip.id, editor.selectedClip?.timelineStart == clip.timelineStart + move
                else { throw EditorError("Wrong move on \(clip.name) at \(zoom) pt/s") }
                editor.undoManager.undo()
                guard editor.project.clips == project.clips else { throw EditorError("Move undo changed the project") }
            }
            try await interruptDrag(editor, project, zoom, window, scroll)
            try await menuAfterJump(editor, project, zoom, window, scroll)
            window.captionLane = true
            for i in [0, 83, 11, 0] {
                let cue = project.captions[i]
                let center = cue.startTime + 2
                editor.selectCaption(nil)
                editor.seek(to: center)
                try await Task.sleep(for: .milliseconds(180))
                try await press("Caption, \(editor.clock(cue.startTime)), \(cue.duration.durationText), \(cue.text)") {
                    editor.selectedCaptionId == cue.id && editor.playhead == cue.startTime
                }
                editor.selectCaption(nil)
                try await Task.sleep(for: .milliseconds(90))
                try await window.gesture(in: scroll, x: center * zoom)
                guard editor.selectedCaptionId == cue.id, editor.playhead == cue.startTime else {
                    throw EditorError("Wrong caption click on \(cue.text) at \(zoom) pt/s")
                }
                try await window.gesture(in: scroll, x: center * zoom, delta: zoom * 3)
                guard let moved = editor.selectedCaption, moved.id == cue.id, moved.startTime == cue.startTime + 3,
                      moved.duration == cue.duration, moved.linkedClipID == nil else {
                    let actual = editor.selectedCaption.map { "\($0.text) at \($0.startTime)" } ?? "none"
                    throw EditorError("Expected \(cue.text) at \(cue.startTime + 3), got \(actual) at \(zoom) pt/s")
                }
                editor.undoManager.undo()
                guard editor.project.captions == project.captions else { throw EditorError("Caption undo lost a link") }
            }
            try await interruptDrag(editor, project, zoom, window, scroll)
            try await menuAfterJump(editor, project, zoom, window, scroll)
            window.captionLane = false
            editor.showPage(.edit)
        }
        print("Passed 37 AX presses, 33 clicks, 7 thumbnails, 7 trims, 33 moves, 6 menu actions, 46 undos and 12 interrupted drags")
    }

    /// Keep references across a pan that removes earlier neighbors from
    /// both lanes. The original buttons must still act on their own items.
    private static func keepAccessibleTargetsWhilePanning(_ editor: EditorStore, _ project: ClipProject,
                                                           _ zoom: Double, _ scroll: NSScrollView) async throws {
        let app = AXUIElementCreateApplication(getpid())
        let index = Int(88 / zoom)
        let clip = project.clips[index], cue = project.captions[index]
        let clipName = "Video, \(clip.name), \(editor.clock(clip.timelineStart)), \(clip.timelineDuration.durationText)"
        let cueName = "Caption, \(editor.clock(cue.startTime)), \(cue.duration.durationText), \(cue.text)"
        guard let shot = button(named: clipName, in: app), let caption = button(named: cueName, in: app) else {
            throw EditorError("Missing controls before the pan at \(zoom) pt/s")
        }
        scroll.contentView.scroll(to: NSPoint(x: 180, y: 0))
        scroll.reflectScrolledClipView(scroll.contentView)
        try await Task.sleep(for: .milliseconds(250))
        guard abs(scroll.documentVisibleRect.minX - 180) < 0.5 else {
            throw EditorError("Failed to pan at \(zoom) pt/s")
        }
        try await press(clipName, retained: shot) {
            editor.selectedClipId == clip.id && editor.playhead == clip.timelineStart
        }
        try await press(cueName, retained: caption) {
            editor.selectedCaptionId == cue.id && editor.playhead == cue.startTime
        }
        editor.showPage(.edit)
        editor.selectCaption(nil)
        editor.seek(to: 0)
        try await Task.sleep(for: .milliseconds(250))
        print("Verified retained accessibility targets at \(zoom) pt/s")
    }

    // Keep a real menu over a distant seek that changes every visible
    // item. A command must belong to the original clip or caption.
    private static func menuAfterJump(_ editor: EditorStore, _ project: ClipProject, _ zoom: CGFloat,
                                      _ window: TimelineWindow, _ scroll: NSScrollView) async throws {
        editor.selectClip(nil)
        editor.seek(to: 2.5)
        try await Task.sleep(for: .milliseconds(250))
        let menu = try window.menu(at: 2.5 * zoom, in: scroll)
        let caption = window.captionLane
        let action = caption ? "Delete Caption" : "Delete"
        let index = menu.indexOfItem(withTitle: action)
        guard index >= 0, menu.items[index].isEnabled else {
            throw EditorError("Missing \(action) in the timeline menu")
        }
        if !caption {
            guard menu.item(withTitle: "Move Earlier")?.isEnabled == false,
                  menu.item(withTitle: "Move Later")?.isEnabled == true else {
                throw EditorError("Wrong move actions on the first clip")
            }
        }
        editor.seek(to: project.clips[125].timelineStart + 2)
        try await Task.sleep(for: .milliseconds(300))
        guard scroll.contentView.bounds.minX > 5 * zoom else { throw EditorError("Menu test failed to jump") }
        menu.performActionForItem(at: index)
        let end = ContinuousClock.now + .seconds(2)
        while editor.project.captions.count == project.captions.count && ContinuousClock.now < end {
            try await Task.sleep(for: .milliseconds(20))
        }
        var clips = project.clips
        if !caption { clips.removeFirst() }
        guard editor.project.clips == clips, editor.project.captions.elementsEqual(project.captions.dropFirst()) else {
            throw EditorError("\(action) missed its original target at \(zoom) pt/s")
        }
        editor.undoManager.undo()
        guard editor.project.clips == project.clips && editor.project.captions == project.captions else {
            throw EditorError("Undo after \(action) did not restore every link")
        }
        editor.seek(to: 0)
        try await Task.sleep(for: .milliseconds(250))
        print("Verified \(action) after jumping at \(zoom) pt/s")
    }

    private static func interruptDrag(_ editor: EditorStore, _ project: ClipProject, _ zoom: CGFloat,
                                      _ window: TimelineWindow, _ scroll: NSScrollView) async throws {
        // Replace the visible set before and after crossing the drag
        // threshold. Releasing must never move the new occupant.
        for started in [false, true] {
            let down = 2.5 * zoom
            try await Task.sleep(for: .milliseconds(100))
            try window.send(.leftMouseDown, at: down, in: scroll)
            try await Task.sleep(for: .milliseconds(40))
            if started {
                try window.send(.leftMouseDragged, at: down + 5, in: scroll)
                try await Task.sleep(for: .milliseconds(80))
            }
            editor.seek(to: project.clips[125].timelineStart + 2)
            try await Task.sleep(for: .milliseconds(300))
            guard scroll.contentView.bounds.minX > down + 6 else { throw EditorError("Drag test failed to jump") }
            let release = scroll.contentView.bounds.minX + down + 6
            try window.send(.leftMouseDragged, at: release, in: scroll)
            try await Task.sleep(for: .milliseconds(50))
            try window.send(.leftMouseUp, at: release, in: scroll)
            try await Task.sleep(for: .milliseconds(200))
            guard editor.project.clips == project.clips, editor.project.captions == project.captions else {
                for (before, after) in zip(project.clips, editor.project.clips) where before != after {
                    print("Changed during jump", before.name, before.timelineStart, after.name, after.timelineStart)
                }
                throw EditorError("Drag changed clips across a jump at \(zoom) pt/s")
            }
            editor.seek(to: 0)
            try await Task.sleep(for: .milliseconds(250))
        }
    }
}
