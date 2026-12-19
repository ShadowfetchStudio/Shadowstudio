import SwiftUI

struct SelectionOutline: View {
    let selected: Bool
    @Environment(\.editorDisplay) private var display

    /// The light stroke separates dark media, the dark stroke separates
    /// light captions. Paint both after all overlapping items.
    static func drawOverview(_ rect: CGRect, in context: GraphicsContext, emphasized: Bool) {
        let shape = Path(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), cornerRadius: 3)
        context.stroke(shape, with: .color(.white), lineWidth: emphasized ? 4 : 3)
        context.stroke(shape, with: .color(.black), lineWidth: emphasized ? 2 : 1.5)
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 5)
        if selected {
            shape.strokeBorder(.white, lineWidth: display.emphasizeSelection ? 4 : 3)
            shape.strokeBorder(.black, lineWidth: 1)
        } else {
            shape.strokeBorder(Color.primary.opacity(display.emphasizeSelection ? 0.8 : 0.24), lineWidth: 0.75)
        }
    }
}

/// Expose a native button and help for each visible clip and caption.
/// Build its menu on demand. An open menu keeps the original item's actions
/// even if scrolling reuses this view for a different item.
struct TimelineTarget: NSViewRepresentable {
    let label: String
    let help: String
    let selected: Bool
    let menu: () -> NSMenu
    let activate: () -> Void

    func makeNSView(context: Context) -> Target { makeTarget() }

    func makeTarget() -> Target {
        let view = Target()
        view.setAccessibilityElement(true)
        view.setAccessibilityRole(.button)
        return view
    }

    func updateNSView(_ view: Target, context: Context) { configure(view) }

    func configure(_ view: Target) {
        if view.actions?.label != label { view.setAccessibilityLabel(label) }
        if view.actions?.selected != selected { view.setAccessibilitySelected(selected) }
        if view.toolTip != help { view.toolTip = help }
        view.actions = self
    }

    static func dismantleNSView(_ view: Target, coordinator: ()) {
        view.actions = nil
    }

    final class Target: NSView {
        var actions: TimelineTarget?

        override func menu(for event: NSEvent) -> NSMenu? { actions?.menu() }

        override func accessibilityPerformShowMenu() -> Bool {
            guard let menu = actions?.menu(), window != nil else { return false }
            // Return the accessibility action before entering menu tracking.
            DispatchQueue.main.async { [weak self] in
                guard let self, self.window != nil else { return }
                menu.popUp(positioning: nil, at: NSPoint(x: self.bounds.midX, y: self.bounds.midY), in: self)
            }
            return true
        }

        override func accessibilityPerformPress() -> Bool {
            guard let actions else { return false }
            actions.activate()
            return true
        }
    }
}


/// Share hit testing and drag handling when there is no room for trim
/// handles. Keep the same content, menu, preview and commit as a wide item.
struct ShortTimelineItem<Content: View> {
    enum Contents {
        case media((Double, Double) -> Content)
        case caption(String)
    }

    let id: UUID
    let time: Double
    let duration: Double
    let target: TimelineTarget
    let contents: Contents
    let click: (Double) -> Void
    let preview: (Double, Bool) -> Double
    let commit: (Double) -> Void
}

struct ShortTimelineLane<Content: View>: View {
    let items: [ShortTimelineItem<Content>]
    let store: EditorStore
    let viewport: TimelineViewport
    let height: Double
    let fill: Color
    @Environment(\.editorDisplay) private var display
    @State private var draft: (id: UUID, time: Double)?

    private func item(at x: Double) -> ShortTimelineItem<Content>? {
        items.last { item in
            let left = viewport.x(item.time)
            return x >= left && x < left + viewport.length(item.time, item.time + item.duration)
        }
    }

    var body: some View {
        let buttons = items.map { item in
            let moving = draft?.id == item.id
            let time = moving ? draft?.time ?? item.time : item.time
            let rect = CGRect(x: viewport.x(time) - viewport.left, y: 0,
                              width: viewport.length(time, time + item.duration), height: height)
            return TimelineButtons.Button(id: item.id, rect: rect, target: item.target, moving: moving, time: time)
        }
        ZStack(alignment: .leading) {
            Canvas { context, _ in
                let border = Color.primary.opacity(display.emphasizeSelection ? 0.8 : 0.24)
                for button in buttons {
                    let path = Path(roundedRect: button.rect, cornerRadius: 5)
                    context.fill(path, with: .color(button.moving ? fill.opacity(0.86) : fill))
                    context.stroke(path, with: .color(border), lineWidth: 0.75)
                }
            }
            if case .media = items.first?.contents, buttons.contains(where: { $0.rect.width > TimelineViewport.labelWidth }) {
                ForEach(buttons.indices, id: \.self) { index in
                    let button = buttons[index]
                    if button.rect.width > TimelineViewport.labelWidth, case .media(let render) = items[index].contents {
                        render(button.rect.width, button.time)
                            .frame(width: button.rect.width, height: height, alignment: .leading)
                            .clipShape(RoundedRectangle(cornerRadius: 5))
                            .offset(x: button.rect.minX)
                    }
                }
            }
            if let selected = buttons.first(where: { $0.target.selected }) {
                SelectionOutline(selected: true)
                    .frame(width: selected.rect.width, height: height)
                    .offset(x: selected.rect.minX)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .overlay {
            TimelineButtons(buttons: buttons, labels: captionLabels(for: buttons))
                .contentShape(Rectangle())
                .onTapGesture(coordinateSpace: .named("timeline")) { point in
                    let time = point.x / viewport.zoom
                    if let item = item(at: point.x) {
                        item.click(time)
                    } else {
                        store.selectClip(nil)
                        store.pause()
                        store.seek(to: store.project.frame(time))
                    }
                }
                .gesture(drag)
        }
        .frame(width: viewport.width, height: height)
        .offset(x: viewport.left)
        .onChange(of: viewport) { _, _ in
            if let draft, !items.contains(where: { $0.id == draft.id }) { self.draft = nil }
        }
    }

    private func captionLabels(for buttons: [TimelineButtons.Button]) -> [TimelineButtons.Label] {
        guard case .caption = items.first?.contents else { return [] }
        return buttons.indices.compactMap { index in
            let rect = buttons[index].rect
            guard rect.width > TimelineViewport.labelWidth, case .caption(let text) = items[index].contents else { return nil }
            return TimelineButtons.Label(text: text, rect: rect)
        }
    }

    // A jump during a drag must never transfer a draft to the item that
    // subsequently occupies the same position on screen.
    private var drag: some Gesture {
        DragGesture(minimumDistance: 4, coordinateSpace: .named("timeline"))
            .onChanged { value in
                guard let item = item(at: value.startLocation.x),
                      draft == nil || draft?.id == item.id else { return }
                let time = item.time + value.translation.width / viewport.zoom
                draft = (item.id, item.preview(time, draft == nil))
            }
            .onEnded { value in
                defer { draft = nil }
                guard let draft, let item = item(at: value.startLocation.x), item.id == draft.id else { return }
                item.commit(draft.time)
            }
    }
}

/// Keep individual menu and accessibility targets without rebuilding the
/// SwiftUI gesture hierarchy for every small interval on each jump.
private struct TimelineButtons: NSViewRepresentable {
    struct Button: Identifiable {
        let id: UUID
        let rect: CGRect
        let target: TimelineTarget
        let moving: Bool
        let time: Double
    }
    struct Label: Equatable {
        let text: String
        let rect: CGRect
    }
    let buttons: [Button]
    let labels: [Label]

    final class Container: NSView {
        let slots = TimelineSlots<Button>()
        var controls: [Int: TimelineTarget.Target] = [:]
        var labels: [Label] = []

        // A short cue has room for a single line. Paint these together
        // while each native button keeps the full text, Help and menu.
        override func draw(_ dirtyRect: NSRect) {
            guard !labels.isEmpty else { return }
            let font = NSFont.systemFont(ofSize: NSFont.preferredFont(forTextStyle: .callout).pointSize, weight: .medium)
            let height = ceil(font.ascender - font.descender + font.leading)
            let paragraph = NSMutableParagraphStyle()
            paragraph.lineBreakMode = .byTruncatingTail
            let attributes: [NSAttributedString.Key: Any] = [
                .font: font, .paragraphStyle: paragraph, .foregroundColor: NSColor.black
            ]
            for label in labels where label.rect.intersects(dirtyRect) {
                let area = CGRect(x: label.rect.minX + 6, y: floor(label.rect.midY - height / 2),
                                  width: label.rect.width - 12, height: height)
                (label.text as NSString).draw(in: area, withAttributes: attributes)
            }
        }
    }

    func makeNSView(context: Context) -> Container { Container() }

    func updateNSView(_ view: Container, context: Context) {
        if labels != view.labels {
            view.labels = labels
            view.needsDisplay = true
        }
        // Keep the same AX element while an item remains visible, even
        // when earlier neighbors enter or leave the drawing window.
        let cells = view.slots.cells(for: buttons)
        let active = Set(cells.map(\.id))
        for slot in view.controls.keys where !active.contains(slot) {
            let old = view.controls.removeValue(forKey: slot)
            old?.actions = nil
            old?.removeFromSuperview()
        }
        for cell in cells {
            let button = cell.item
            let target: TimelineTarget.Target
            if let reused = view.controls[cell.id] {
                target = reused
            } else {
                target = button.target.makeTarget()
                view.controls[cell.id] = target
                view.addSubview(target)
            }
            target.frame = button.rect
            button.target.configure(target)
        }
    }

    static func dismantleNSView(_ view: Container, coordinator: ()) {
        for target in view.controls.values { target.actions = nil }
    }
}
