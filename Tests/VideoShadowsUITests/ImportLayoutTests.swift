import AppKit
import SwiftUI
import Testing
@testable import VideoShadowsCore
@testable import VideoShadowsUI

/// Import where Studio shows it: beside the room rail, in the width the rail leaves (`StudioSurface`). A fixed width is
/// not the same. On macOS 27.0.1 the split view and its inspector never settle in one that is hardly wide enough.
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
/// stopped names itself and the others are still tried.
@Suite(.serialized) struct ImportLayoutTests {
    enum Arrangement: String, CaseIterable, Codable, Sendable {
        case smallest, empty, startsWithoutInspector, widestColumns, narrowestColumns, resized
    }

    @MainActor static func settle(_ arrangement: Arrangement) {
        _ = NSApplication.shared
        let model = arrangement == .empty ? AppModel(engine: nil) : Fixtures.model()
        model.showInspector = arrangement != .startsWithoutInspector
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: ImportInStudio.smallest), styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: ImportInStudio(model: model))
        func wait() { RunLoop.main.run(until: Date().addingTimeInterval(0.6)) }
        func splits(_ view: NSView) -> [NSSplitView] { ((view as? NSSplitView).map { [$0] } ?? []) + view.subviews.flatMap(splits) }
        func drag(sidebar: CGFloat, inspector: CGFloat) {
            for split in splits(window.contentView!) where split.isVertical && split.arrangedSubviews.count > 1 {
                split.setPosition(sidebar, ofDividerAt: 0)
                let last = split.arrangedSubviews.count - 2
                if last > 0 { split.setPosition(split.bounds.width - inspector, ofDividerAt: last) }
                wait()
            }
        }
        wait()
        precondition(!splits(window.contentView!).isEmpty)
        if arrangement == .widestColumns { drag(sidebar: 300, inspector: 420) }
        if arrangement == .narrowestColumns { drag(sidebar: 180, inspector: 260) }
        for width in arrangement == .resized ? stride(from: 1500.0, through: 1120, by: -20).map({ $0 }) : [] {
            window.setContentSize(NSSize(width: width, height: 650))
            RunLoop.main.run(until: Date().addingTimeInterval(0.03))
        }
        for _ in 0..<4 {
            model.showInspector.toggle()
            wait()
        }
        window.close()
    }

    @Test(arguments: Arrangement.allCases) func settles(_ arrangement: Arrangement) async {
        await #expect(processExitsWith: .success, "\(arrangement.rawValue) never settled") { [arrangement] in
            await MainActor.run { Self.settle(arrangement) }
        }
    }
}
