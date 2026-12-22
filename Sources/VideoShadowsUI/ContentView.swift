import SwiftUI
import StudioKit
import UniformTypeIdentifiers
import VideoShadowsCore

public struct ContentView: View {
    @Bindable var model: AppModel
    @Environment(\.openWindow) private var openWindow
    @Environment(\.undoManager) private var undoManager
    @SceneStorage("sidebarSelection") private var storedSelection = "discover"
    @SceneStorage("import.showInspector") private var storedInspector = true
    @FocusState private var urlFieldFocused: Bool
    @FocusState private var searchFocused: Bool
    @State private var dropTargeted = false

    public init(model: AppModel) { self.model = model }

    public var body: some View {
        NavigationSplitView {
            SidebarView(model: model)
                .navigationSplitViewColumnWidth(min: 180, ideal: 210, max: 300)
        } detail: {
            detail
                .frame(minWidth: 520, maxWidth: .infinity, minHeight: 360, maxHeight: .infinity)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    VStack(spacing: 0) {
                        if let problem = model.libraryProblem {
                            LibraryProblemBar(model: model, problem: problem)
                            Divider()
                        } else if model.queueRefreshFailed {
                            HStack {
                                Label("Queue refresh failed. The list may be out of date.", systemImage: "exclamationmark.triangle")
                                Spacer()
                                Button("Retry") { Task { await model.refreshJobs() } }
                                    .accessibilityLabel("Retry queue refresh")
                                    .disabled(model.refreshingJobs)
                            }
                            .padding(8)
                            Divider()
                        }
                        if model.showLog {
                            Divider()
                            ActivityLogView(model: model)
                        }
                        Divider()
                        ActivityBar(model: model)
                    }
                }
                .overlay(alignment: .bottom) {
                    NoticeStack(model: model).padding(.bottom, 40)
                }
        }
        .inspector(isPresented: $model.showInspector) {
            InspectorView(model: model)
                .inspectorColumnWidth(min: 260, ideal: 300, max: 420)
        }
        .navigationTitle(model.selection?.title ?? "Import")
        .navigationSubtitle(subtitle)
        .toolbar { toolbar }
        .searchable(text: $model.searchText, placement: .toolbar, prompt: searchPrompt)
        .searchFocused($searchFocused)
        .modifier(SearchScopes(model: model))
        .focusedSceneValue(\.appModel, model)
        .dropDestination(for: String.self) { items, _ in
            model.addURLs(from: items.joined(separator: "\n"))
            return true
        } isTargeted: { dropTargeted = $0 }
        .overlay {
            if dropTargeted {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(Color.accentColor, lineWidth: 3)
                    .padding(4)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .sheet(item: $model.editingJob) { job in
            EditJobSheet(model: model, job: job)
        }
        .sheet(isPresented: Binding(get: { !model.schedulingJobs.isEmpty }, set: { if !$0 { model.schedulingJobs = [] } })) {
            ScheduleSheet(model: model, jobs: model.schedulingJobs)
        }
        .confirmationDialog(removeTitle, isPresented: Binding(get: { !model.confirmRemove.isEmpty }, set: { if !$0 { model.confirmRemove = [] } }), titleVisibility: .visible) {
            Button("Remove", role: .destructive) {
                let ids = model.confirmRemove.map(\.id)
                model.confirmRemove = []
                Task { await model.remove(ids, undoManager: undoManager) }
            }
            .keyboardShortcut(.defaultAction)
        } message: {
            Text("Items leave the queue and library list. Downloaded files stay on disk, and you can undo this.")
        }
        .confirmationDialog(eraseTitle, isPresented: $model.confirmErase, titleVisibility: .visible) {
            Button("Erase", role: .destructive) { Task { await model.eraseRemoved(undoManager: undoManager) } }
        } message: {
            Text("Their addresses, titles, transcripts and unfinished files are deleted. You can’t undo this. Finished downloads stay on disk with their source details. Earlier backups keep the history.")
        }
        .confirmationDialog(partialsTitle, isPresented: Binding(get: { !model.confirmCleanPartials.isEmpty }, set: { if !$0 { model.confirmCleanPartials = [] } }), titleVisibility: .visible) {
            Button("Delete Partial Files", role: .destructive) {
                let list = model.confirmCleanPartials
                model.confirmCleanPartials = []
                Task { await model.deletePartials(list) }
            }
        } message: {
            Text("Only unfinished download fragments are deleted. Finished media is never touched.")
        }
        .onChange(of: model.focusURLField) { _, focus in
            if focus {
                urlFieldFocused = true
                model.focusURLField = false
            }
        }
        .onChange(of: model.focusSearch) { _, focus in
            if focus {
                searchFocused = true
                model.focusSearch = false
            }
        }
        .onChange(of: model.selection) { _, item in storedSelection = Self.encode(item) }
        .onChange(of: model.showInspector) { _, shown in storedInspector = shown }
        .onChange(of: model.playerRequest) { _, request in
            if let request {
                openWindow(value: request)
                model.playerRequest = nil
            }
        }
        .onAppear {
            model.selection = Self.decode(storedSelection)
            model.showInspector = storedInspector
        }
        .preferredColorScheme(model.appearance.colorScheme)
        .task { await model.start() }
    }

    @ViewBuilder private var detail: some View {
        switch model.selection ?? .discover {
        case .discover: DiscoverView(model: model)
        case .queue: QueueView(model: model)
        case .library: LibraryView(model: model, item: .library)
        case .clips: LibraryView(model: model, item: .clips)
        case .transcripts: TranscriptsView(model: model)
        case .project, .tag: LibraryView(model: model, item: model.selection ?? .library)
        }
    }

    private func inspectFromToolbar() {
        guard model.prepareToolbarInspection() else { return }
        Task { await model.inspect() }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            TextField("Paste a video or playlist address", text: $model.toolbarURL)
                .textFieldStyle(.roundedBorder)
                .frame(minWidth: 180, idealWidth: 260, maxWidth: 420)
                .focused($urlFieldFocused)
                .onSubmit {
                    if !model.toolbarURL.isEmpty { inspectFromToolbar() }
                }
                .help("Paste a link and press Return to inspect it (⌘L)")
                .accessibilityLabel("Web address")
        }
        ToolbarItem(placement: .primaryAction) {
            Button(action: inspectFromToolbar) {
                Label("Inspect", systemImage: "magnifyingglass")
            }
            .help("Find downloadable media at the addresses (⌘↩)")
            .disabled((model.urlsInField.isEmpty && model.toolbarURL.isEmpty) || model.isInspecting)
        }
        ToolbarItem(placement: .primaryAction) {
            Button {
                Task { await model.addChecked(start: false) }
            } label: {
                Label("Add to Queue", systemImage: "text.badge.plus")
            }
            .help("Add the selected items to the queue without starting")
            .disabled(model.checkedCandidates.isEmpty)
        }
        ToolbarItem(placement: .primaryAction) {
            Button {
                Task { await model.toggleQueue() }
            } label: {
                if model.isQueueRunning {
                    Label("Pause Queue", systemImage: "pause.fill")
                } else {
                    Label("Start Queue", systemImage: "play.fill")
                }
            }
            .help(model.isQueueRunning ? "Pause downloads; unfinished items can resume later (⌘R)" : "Download everything waiting in the queue (⌘R)")
            .disabled(!model.engineState.isRunning)
        }
        // One stable control, including during the inspector transition.
        // Moving the button between toolbars can strand keyboard or AX focus.
        ToolbarItem(placement: .primaryAction) {
            Button {
                model.showInspector.toggle()
            } label: {
                Label("Inspector", systemImage: "sidebar.trailing")
            }
            .accessibilityValue(model.showInspector ? "Shown" : "Hidden")
            .help(model.showInspector ? "Hide details (⌥⌘I)" : "Show details (⌥⌘I)")
        }
    }

    private var subtitle: String {
        switch model.selection ?? .discover {
        case .discover: model.candidates.isEmpty ? "" : "\(model.checkedCandidates.count) of \(model.candidates.count) selected"
        case .queue: model.isQueueRunning ? "Downloading" : "\(model.activeCount) waiting"
        case .library: "\(model.libraryCount) items"
        case .clips: "\(model.clipJobs.count) clips"
        case .transcripts: ""
        case .project, .tag: "\(model.jobs(for: model.selection ?? .library).count) items"
        }
    }

    private var searchPrompt: String {
        switch model.selection ?? .discover {
        case .transcripts: "Search transcripts"
        case .discover: "Filter results"
        default: "Title, project, tag or folder"
        }
    }

    private var removeTitle: String {
        model.confirmRemove.count == 1 ? "Remove “\(model.confirmRemove[0].displayTitle)”?" : "Remove \(model.confirmRemove.count) items?"
    }

    private var eraseTitle: String {
        model.removedJobs.count == 1 ? "Erase 1 removed item?" : "Erase \(model.removedJobs.count) removed items?"
    }

    private var partialsTitle: String {
        let total = model.confirmCleanPartials.reduce(Int64(0)) { $0 + $1.bytes }
        return "Delete \(model.confirmCleanPartials.count) partial download\(model.confirmCleanPartials.count == 1 ? "" : "s") (\(Format.bytes(total)))?"
    }

    static func encode(_ item: SidebarItem?) -> String {
        switch item ?? .discover {
        case .project(let name): "project:" + name
        case .tag(let name): "tag:" + name
        case let fixed: fixed.title.lowercased()
        }
    }

    static func decode(_ text: String) -> SidebarItem {
        if text.hasPrefix("project:") { return .project(String(text.dropFirst(8))) }
        if text.hasPrefix("tag:") { return .tag(String(text.dropFirst(4))) }
        return SidebarItem.fixed.first { $0.title.lowercased() == text } ?? .discover
    }
}

/// Shown while the engine runs without a library. It stays until the library opens.
struct LibraryProblemBar: View {
    var model: AppModel
    var problem: String
    @State var confirmEmpty = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            InkLabel(text: problem)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                RestoreBackupButton(model: model)
                Button("Try Again") { Task { await model.reopenLibrary() } }
                    .disabled(model.switchingLibrary)
                if model.switchingLibrary { ProgressView().controlSize(.small).accessibilityLabel("Opening library") }
                Spacer()
                if model.canStartEmpty {
                    Button("Start with an Empty Library…") { confirmEmpty = true }
                        .disabled(model.switchingLibrary || !model.engineState.isRunning)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .confirmationDialog("Start with an empty library?", isPresented: $confirmEmpty, titleVisibility: .visible) {
            Button("Start with an Empty Library", role: .destructive) { Task { await model.startWithEmptyLibrary() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(Self.emptyMessage(folder: model.hello?.dataDir ?? ""))
        }
    }

    static func emptyMessage(folder: String) -> String {
        "If you have a backup, cancel and restore it instead. Your queue, library list and settings start empty. "
            + "Downloaded files stay where they are. The damaged library is kept in a “Replaced Library” folder in \((folder as NSString).abbreviatingWithTildeInPath)."
    }
}

private struct SearchScopes: ViewModifier {
    @Bindable var model: AppModel

    func body(content: Content) -> some View {
        if model.selection == .queue {
            content.searchScopes($model.queueFilter, activation: .onSearchPresentation) {
                ForEach(QueueFilter.allCases) { Text($0.rawValue).tag($0) }
            }
        } else {
            content
        }
    }
}

struct SidebarView: View {
    @Bindable var model: AppModel

    var body: some View {
        List(selection: $model.selection) {
            Section {
                ForEach(SidebarItem.fixed, id: \.self) { item in
                    RoomAppearance.sidebarLabel(item.title, item.symbol)
                        .badge(badge(for: item))
                        .tag(item)
                        .accessibilityLabel(accessibility(item))
                }
            } header: {
                Text("Media Import").foregroundStyle(Color(nsColor: .labelColor))
            }
            if !model.projects.isEmpty {
                Section("Projects") {
                    ForEach(model.projects, id: \.self) { name in
                        RoomAppearance.sidebarLabel(name, "folder").tag(SidebarItem.project(name))
                    }
                }
            }
            if !model.tags.isEmpty {
                Section("Tags") {
                    ForEach(model.tags, id: \.self) { name in
                        RoomAppearance.sidebarLabel(name, "tag").tag(SidebarItem.tag(name))
                    }
                }
            }
        }
        .listStyle(.sidebar)
        .dropDestination(for: String.self) { items, _ in
            model.addURLs(from: items.joined(separator: "\n"))
            return true
        }
    }

    private func badge(for item: SidebarItem) -> Int {
        switch item {
        case .queue: model.activeCount
        case .discover: model.candidates.count
        default: 0
        }
    }

    private func accessibility(_ item: SidebarItem) -> String {
        let count = badge(for: item)
        return count > 0 ? "\(item.title), \(count)" : item.title
    }
}

public struct AppModelKey: FocusedValueKey {
    public typealias Value = AppModel
}

extension FocusedValues {
    public var appModel: AppModel? {
        get { self[AppModelKey.self] }
        set { self[AppModelKey.self] = newValue }
    }
}
