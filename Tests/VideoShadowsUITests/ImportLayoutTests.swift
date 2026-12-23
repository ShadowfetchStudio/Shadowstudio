import AppKit
import SwiftUI
import Testing
@testable import VideoShadowsCore
@testable import VideoShadowsUI

/// Import where Studio shows it: beside the room rail, in the width the rail leaves (`StudioSurface`).
/// On macOS 27.0.1 this has crashed in every arrangement (SS-114), while the real app has not.
struct ImportInStudio: View {
    static let smallest = CGSize(width: 1120, height: 650)
    let model: AppModel

    var body: some View {
        HStack(spacing: 0) {
            Color.clear.frame(width: 71)
            Divider()
            ZStack { ContentView(model: model) }
                .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
        .frame(minWidth: Self.smallest.width, minHeight: Self.smallest.height)
    }
}

/// SS-114. macOS stops an app whose window never settles. Each arrangement runs in a program of its own, so one that is
/// stopped names itself and the others are still tried. SS-125: no column may end outside the window.
@Suite(.serialized) struct ImportLayoutTests {
    enum Arrangement: String, CaseIterable, Codable, Sendable {
        case smallest, roomy, empty, startsWithoutInspector, widestColumns, narrowestColumns, resized
    }

    /// The sidebar, the page and the inspector, from left to right, in the window.
    @MainActor struct Columns {
        let window: NSWindow
        let sidebar, inspector: NSSplitView

        init(_ window: NSWindow) {
            func splits(_ view: NSView) -> [NSSplitView] { ((view as? NSSplitView).map { [$0] } ?? []) + view.subviews.flatMap(splits) }
            let found = splits(window.contentView!).filter { $0.isVertical && $0.arrangedSubviews.count > 1 }
            precondition(found.count == 2, "\(found.count) split views")
            self.window = window
            (inspector, sidebar) = (found[0], found[1])  // The inspector's holds the sidebar's.
        }

        var sidebarWidth: CGFloat { sidebar.arrangedSubviews[0].frame.width }
        var inspectorWidth: CGFloat { inspector.arrangedSubviews[1].frame.width }

        var widths: String { "Window \(window.frame.width), sidebar \(sidebarWidth), inspector \(inspectorWidth)" }

        func drag(sidebar width: CGFloat, inspector other: CGFloat) {
            sidebar.setPosition(width, ofDividerAt: 0)
            inspector.setPosition(inspector.bounds.width - other, ofDividerAt: 0)
        }

        func fits(_ step: String) {
            let end = inspector.convert(inspector.bounds, to: nil).maxX
            #expect(end <= window.frame.width + 0.5, "\(step): the page ends outside its window. \(widths)")
        }
    }

    @MainActor static func settle(_ arrangement: Arrangement) {
        _ = NSApplication.shared
        let model = arrangement == .empty ? AppModel(engine: nil) : Fixtures.model()
        model.showInspector = arrangement != .startsWithoutInspector
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: arrangement == .roomy ? CGSize(width: 1500, height: 820) : ImportInStudio.smallest), styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: ImportInStudio(model: model))
        func wait(_ seconds: Double = 0.6) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }
        wait()
        let columns = Columns(window)
        columns.fits("start")
        switch arrangement {
        case .smallest, .roomy, .empty, .startsWithoutInspector: break
        case .widestColumns:
            columns.drag(sidebar: 300, inspector: 420)
            wait()
            columns.fits("dragged")
            model.showInspector = false
            wait()
            columns.drag(sidebar: 300, inspector: 420)
            wait()
        case .narrowestColumns:
            columns.drag(sidebar: 180, inspector: 260)
            wait()
            #expect(columns.sidebarWidth < 190 && columns.inspectorWidth < 270, "\(columns.widths)")
        case .resized:
            window.setContentSize(NSSize(width: 1500, height: 650))
            wait()
            columns.drag(sidebar: 300, inspector: 420)
            wait()
            columns.fits("wide")
            #expect(columns.sidebarWidth > 290 && columns.inspectorWidth > 410, "A large window gives the columns all their range. \(columns.widths)")
            for width in stride(from: 1500.0, through: 1120, by: -20) {
                window.setContentSize(NSSize(width: width, height: 650))
                wait(0.03)
            }
            wait()
            columns.fits("small again")
        }
        for turn in 0..<4 {
            model.showInspector.toggle()
            wait()
            columns.fits("turn \(turn)")
        }
        window.close()
    }

    @Test(arguments: Arrangement.allCases) func settles(_ arrangement: Arrangement) async {
        await #expect(processExitsWith: .success, "\(arrangement.rawValue) never settled") { [arrangement = arrangement as Arrangement] in
            await MainActor.run { Self.settle(arrangement) }
        }
    }

    /// Which way of showing the page never settles on macOS 27.0.1? For finding the cause of SS-114 only.
    enum Hosting: String, CaseIterable, Codable, Sendable { case sized, unsized, minimumOnly, controller, unsizedController, noTitlebar }

    @Test(arguments: Hosting.allCases) func settlesHosted(_ hosting: Hosting) async {
        await #expect(processExitsWith: .success, "\(hosting.rawValue) never settled") { [hosting = hosting as Hosting] in
            await MainActor.run {
                _ = NSApplication.shared
                let model = Fixtures.model()
                model.showInspector = true
                let style: NSWindow.StyleMask = hosting == .noTitlebar ? [.borderless, .resizable] : [.titled, .resizable, .fullSizeContentView]
                let window = NSWindow(contentRect: CGRect(origin: .zero, size: ImportInStudio.smallest), styleMask: style, backing: .buffered, defer: false)
                window.isReleasedWhenClosed = false
                let page = ImportInStudio(model: model)
                switch hosting {
                case .controller, .unsizedController:
                    let controller = NSHostingController(rootView: page)
                    if hosting == .unsizedController { controller.sizingOptions = [] }
                    window.contentViewController = controller
                default:
                    let view = NSHostingView(rootView: page)
                    if hosting == .unsized { view.sizingOptions = [] }
                    if hosting == .minimumOnly { view.sizingOptions = .minSize }
                    window.contentView = view
                }
                window.setContentSize(ImportInStudio.smallest)
                for _ in 0..<4 {
                    RunLoop.main.run(until: Date().addingTimeInterval(0.6))
                    model.showInspector.toggle()
                }
                window.close()
            }
        }
    }
}
