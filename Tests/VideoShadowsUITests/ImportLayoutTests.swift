import AppKit
import SwiftUI
import Testing
@testable import VideoShadowsCore
@testable import VideoShadowsUI

/// macOS stops an app whose window never settles (SS-114, seen on macOS 27.0.1). Each arrangement runs in a program
/// of its own, so one that is stopped names itself and the others are still tried.
@Suite(.serialized) struct ImportLayoutTests {
    enum Part: String, CaseIterable, Codable, Sendable {
        case page, pageWithoutSizing, pageInController, pageWide, pageWithoutInspector, pageEmpty
        case columns, columnsWithField, columnsWithSearch, columnsWithButtons, columnsWithTitles, columnsWithAll, fieldAlone
    }

    @MainActor static func settle(_ part: Part) {
        _ = NSApplication.shared
        let model = part == .pageEmpty ? AppModel(engine: nil) : Fixtures.model()
        model.showInspector = part != .pageWithoutInspector
        let size = CGSize(width: part == .pageWide ? 1338 : 1048, height: part == .pageWide ? 820 : 650)
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: [.titled, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let view: AnyView = switch part {
        case .page, .pageWithoutSizing, .pageInController, .pageWide, .pageWithoutInspector, .pageEmpty: AnyView(ContentView(model: model))
        case .fieldAlone: AnyView(Text("Page").frame(maxWidth: .infinity, maxHeight: .infinity).toolbar { Self.field })
        default: AnyView(Self.columns(model, part))
        }
        let root = view.frame(width: size.width, height: size.height)
        if part == .pageInController {
            window.contentViewController = NSHostingController(rootView: root)
        } else {
            let hosting = NSHostingView(rootView: root)
            if part == .pageWithoutSizing { hosting.sizingOptions = [] }
            window.contentView = hosting
        }
        RunLoop.main.run(until: Date().addingTimeInterval(1))
        model.showInspector.toggle()
        RunLoop.main.run(until: Date().addingTimeInterval(1))
        window.close()
    }

    @MainActor @ToolbarContentBuilder static var field: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            TextField("Paste a video or playlist address", text: .constant("")).textFieldStyle(.roundedBorder)
                .frame(minWidth: 180, idealWidth: 260, maxWidth: 420)
        }
    }

    @MainActor static func columns(_ model: AppModel, _ part: Part) -> some View {
        let all = part == .columnsWithAll
        return NavigationSplitView {
            SidebarView(model: model).navigationSplitViewColumnWidth(min: 180, ideal: 210, max: 300)
        } detail: {
            QueueView(model: model).frame(minWidth: 520, maxWidth: .infinity, minHeight: 360, maxHeight: .infinity)
        }
        .inspector(isPresented: .constant(true)) { InspectorView(model: model).inspectorColumnWidth(min: 260, ideal: 300, max: 420) }
        .modifier(When(all || part == .columnsWithTitles) { AnyView($0.navigationTitle("Queue").navigationSubtitle("3 waiting")) })
        .modifier(When(all || part == .columnsWithField) { AnyView($0.toolbar { Self.field }) })
        .modifier(When(all || part == .columnsWithButtons) { AnyView($0.toolbar {
            ToolbarItem(placement: .primaryAction) { Button("Inspect", systemImage: "magnifyingglass") {} }
            ToolbarItem(placement: .primaryAction) { Button("Add to Queue", systemImage: "text.badge.plus") {} }
            ToolbarItem(placement: .primaryAction) { Button("Inspector", systemImage: "sidebar.trailing") {} }
        }) })
        .modifier(When(all || part == .columnsWithSearch) { AnyView($0.searchable(text: .constant(""), placement: .toolbar)) })
    }

    struct When: ViewModifier {
        let on: Bool
        let change: (Content) -> AnyView
        init(_ on: Bool, _ change: @escaping (Content) -> AnyView) { self.on = on; self.change = change }
        func body(content: Content) -> some View { on ? change(content) : AnyView(content) }
    }

    @Test(arguments: Part.allCases) func settles(_ part: Part) async {
        await #expect(processExitsWith: .success, "\(part.rawValue) never settled") { [part] in
            await MainActor.run { Self.settle(part) }
        }
    }
}
