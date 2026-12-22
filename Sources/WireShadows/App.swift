import Combine
import SwiftUI
import AppKit

#if !arch(arm64) || !os(macOS)
#error("Shadow Studio requires Apple Silicon and macOS 14 or later.")
#endif

@MainActor
public final class NewsDesk {
    let session = LaunchSession()
    private let visibility: AnyCancellable
    public init(onMenuChange: @escaping (Bool) -> Void = { _ in }) {
        visibility = SettingsStore.shared.$menuVisible.removeDuplicates().sink(receiveValue: onMenuChange)
        NoticeRouter.shared.install()
    }
#if DEBUG
    public func openOfflineFixture() {
        let settings = SettingsStore.shared
        settings.autoRefresh = false
        settings.agentsEnabled = false
        settings.bridgeEnabled = false
        session.start()
    }
#endif
    public var migrationInProgress: Bool { !session.busy.isEmpty }
    public func shutdown() { session.engine?.shutdown() }

    public var showInMenu: Bool {
        get { SettingsStore.shared.showMenuExtra }
        set { SettingsStore.shared.showMenuExtra = newValue }
    }
    public func workspace(show: @escaping @MainActor () -> Bool) -> some View {
        NewsContent(session: session, show: show)
    }
    public func menu(show: @escaping @MainActor () -> Bool) -> some View {
        WireMenu(session: session, show: show)
    }
    /// Local text only, so it opens before Wire has a library.
    public static var guide: some View { GuideView() }
    public var settings: some View { NewsSettings(session: session) }
    public func headline() -> String? { session.reader?.selected?.article.title }
    public var commands: some Commands { NewsCommands() }
}

private struct WireMenu: View {
    @ObservedObject var session: LaunchSession
    @Environment(\.openWindow) private var openWindow
    let show: @MainActor () -> Bool

    var body: some View {
        Button("Open Wire") { _ = activate() }
        if let reader = session.reader {
            WireHeadlines(engine: reader.engine, reader: reader, show: activate)
        }
    }

    private func activate() -> Bool {
        openWindow(id: "main")
        NSApp.activate()
        return show()
    }
}

private struct WireHeadlines: View {
    @ObservedObject var engine: NewsEngine
    @ObservedObject var reader: ReaderModel
    let show: @MainActor () -> Bool

    var body: some View {
        Text(ReaderText.quantity(engine.articles.count, "current story", "current stories"))
        if let time = engine.lastChecked { Text("Checked \(time.formatted(date: .abbreviated, time: .shortened))") }
        if !engine.menuHeadlines.isEmpty {
            Divider()
            ForEach(engine.menuHeadlines) { item in
                Button { if show() { reader.openHeadline(item.id) } } label: { Text(verbatim: item.label) }
                    .disabled(reader.panel != nil)
            }
        }
        Divider()
        Button(engine.isFetching ? "Refreshing…" : "Refresh") { Task { await engine.fetchFresh() } }
            .disabled(engine.working)
    }
}

private struct NewsContent: View {
    @ObservedObject var session: LaunchSession
    @Environment(\.openWindow) private var openWindow
    let show: @MainActor () -> Bool
    var body: some View {
        Group {
            if let reader = session.reader {
                ContentView(engine: reader.engine, reader: reader).environmentObject(reader.engine)
            } else { LaunchView(session: session) }
        }
        .wireAppearance()
        .onChange(of: session.reader != nil, initial: true) {
            guard let reader = session.reader else { return }
            NoticeRouter.shared.connect { [weak reader, show, openWindow] in
                guard let reader, reader.engine.settings.notices.enabled else { return }
                openWindow(id: "main")
                NSApp.activate()
                if show() { reader.openInbox() }
            }
        }
    }
}

private struct NewsSettings: View {
    @ObservedObject var session: LaunchSession
    var body: some View {
        if let engine = session.engine {
            SettingsView().environmentObject(engine).frame(width: 704, height: 590)
        } else { Text("Open a research library to change settings.").padding(36) }
    }
}

private struct NewsCommands: Commands {
    var body: some Commands {
        SidebarCommands()
        ToolbarCommands()
        ReaderCommands()
        TextSizeCommands()
        HelpCommands()
    }
}

private struct HelpCommands: Commands {
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandGroup(after: .help) {
            Divider()
            Button("Wire Help") { openWindow(id: "guide") }
                .keyboardShortcut("/", modifiers: .command)
        }
    }
}

private struct InspectorKey: FocusedValueKey { typealias Value = Binding<Bool> }

extension FocusedValues {
    var wireInspector: Binding<Bool>? {
        get { self[InspectorKey.self] }
        set { self[InspectorKey.self] = newValue }
    }
}

private struct ReaderCommands: Commands {
    @FocusedObject private var focusedReader: ReaderModel?
    @FocusedValue(\.wireInspector) private var inspector
    private var reader: ReaderModel? { focusedReader?.panel == nil ? focusedReader : nil }

    var body: some Commands {
        CommandGroup(after: .saveItem) {
            Button("Back Up Research…") { reader?.panel = .backup }
                .disabled(reader == nil || reader?.writing == true || reader?.panel != nil)
        }
        // The same place and shortcut as the other rooms.
        CommandGroup(before: .sidebar) {
            Button(inspector?.wrappedValue == true ? "Hide Inspector" : "Show Inspector") {
                inspector?.wrappedValue.toggle()
            }
                .keyboardShortcut("i", modifiers: [.command, .option])
                .disabled(reader == nil || inspector == nil)
            Divider()
        }
        CommandMenu("Reader") {
            Button("Refresh") { Task { await reader?.engine.fetchFresh() } }
                .keyboardShortcut("r", modifiers: .command)
                .disabled(reader == nil || reader?.engine.working == true)
            Button("Search Stories") {
                reader?.navigate(.search)
                reader?.searchPresented = true
            }
                .keyboardShortcut("f", modifiers: .command).disabled(reader == nil)
            Divider()
            Button("Today") { reader?.navigate(.today) }
                .keyboardShortcut("1", modifiers: .command).disabled(reader == nil)
            Button("Following") {
                reader?.navigate(.following)
                reader?.filters.onlyUpdates = false
            }
                .keyboardShortcut("2", modifiers: .command).disabled(reader == nil)
            Button("Review Followed Updates") { reader?.showUpdates() }
                .keyboardShortcut("2", modifiers: [.command, .shift]).disabled(reader == nil)
            Button("Saved") { reader?.navigate(.saved) }
                .keyboardShortcut("3", modifiers: .command).disabled(reader == nil)
            Button("Search") { reader?.navigate(.search) }
                .keyboardShortcut("4", modifiers: .command).disabled(reader == nil)
            let desks = Desk.allCases.filter { $0 != .breaking && SettingsStore.shared.enabledDesks.contains($0) }
            ForEach(Array(desks.prefix(5).enumerated()), id: \.element) { index, desk in
                Button(desk.title) { reader?.navigate(.desk(desk)) }
                    .keyboardShortcut(KeyEquivalent(Character(String(index + 5))), modifiers: .command)
                    .disabled(reader == nil)
            }
            Divider()
            // J and K work in the reader window; they are not menu key equivalents
            // so they never steal letters from a text field.
            Button("Next Story (J)") { reader?.selectAdjacent(forward: true) }
                .disabled(reader?.items.isEmpty != false)
            Button("Previous Story (K)") { reader?.selectAdjacent(forward: false) }
                .disabled(reader?.items.isEmpty != false)
            Button("Next Unread Story (N)") { reader?.selectNextUnread() }
                .disabled(reader?.items.isEmpty != false)
            Divider()
            let item = reader?.selected
            Button("Open Original") { if let item { reader?.engine.openStory(item.article) } }
                .keyboardShortcut("o", modifiers: .command).disabled(item?.link == nil)
            Button(item?.saved == true ? "Remove from Saved" : "Save Story") {
                if let item { reader?.bookmark(item) }
            }.keyboardShortcut("s", modifiers: .command).disabled(item == nil || reader?.writing == true)
            Button(item?.unread == false ? "Mark Unread" : "Mark Read") {
                if let item { reader?.change(item, .read(item.unread)) }
            }.keyboardShortcut("u", modifiers: [.command, .shift]).disabled(item == nil || reader?.writing == true)
            Button(item?.following == true ? "Unfollow Story" : "Follow Story") {
                if let item { reader?.change(item, .follow(!item.following)) }
            }.keyboardShortcut("l", modifiers: [.command, .shift]).disabled(item == nil || reader?.writing == true)
            Divider()
            Button("Mark All as Read") { reader?.markAllRead() }
                .keyboardShortcut("k", modifiers: .command)
                .disabled(reader?.canMarkAll != true || reader?.writing == true)
            Button("Mark Older Than This as Read") { reader?.markOlderRead() }
                .keyboardShortcut("k", modifiers: [.command, .option])
                .disabled(item == nil || reader?.canMarkAll != true || reader?.writing == true)
            Button("Mark Update Seen") {
                if let item { reader?.markUpdateSeen(item) }
            }.keyboardShortcut("m", modifiers: [.command, .shift])
                .disabled(item?.followUpdate != true || reader?.loading == true || reader?.writing == true)
            Divider()
            Button("Reading Digest…") { reader?.showDigest() }
                .keyboardShortcut("d", modifiers: [.command, .shift])
                .disabled(reader?.items.isEmpty != false || reader?.loading == true)
            Button("Research Library…") { reader?.panel = .library }
                .keyboardShortcut("l", modifiers: .command).disabled(reader == nil)
            Button("Edit Story and Drafts…") { if let item { reader?.panel = .editor(item.id) } }
                .keyboardShortcut("e", modifiers: [.command, .shift]).disabled(item == nil)
            Button("Copy X Draft") { if let item { reader?.engine.copyTweet(item.article) } }
                .keyboardShortcut("c", modifiers: [.command, .shift])
                .disabled(item?.safeLinks != true || item?.article.tweet.isEmpty != false || (item?.article.tweetChars ?? 281) > 280)
            if let reader, let item {
                HandoffCommands(reader: reader, engine: reader.engine, item: item)
            }
            Button("Reveal Exports") { reader?.engine.revealExports() }.disabled(reader == nil)
        }
    }
}

/// View → Bigger Text / Smaller Text / Actual Size for the story reader.
private struct TextSizeCommands: Commands {
    @ObservedObject private var settings = SettingsStore.shared

    var body: some Commands {
        CommandGroup(after: .toolbar) {
            Divider()
            Button("Bigger Text") { settings.adjustReaderSize(by: 1) }
                .keyboardShortcut("+", modifiers: .command)
                .disabled(settings.readerSize >= SettingsStore.readerSizes.upperBound)
            Button("Smaller Text") { settings.adjustReaderSize(by: -1) }
                .keyboardShortcut("-", modifiers: .command)
                .disabled(settings.readerSize <= SettingsStore.readerSizes.lowerBound)
            Button("Actual Size") { settings.adjustReaderSize(by: nil) }
                .keyboardShortcut("0", modifiers: .command)
                .disabled(settings.readerSize == SettingsStore.defaultReaderSize)
            Divider()
        }
    }
}
