import StudioKit
import AppKit
import AVFoundation
import SwiftUI
import UniformTypeIdentifiers

@MainActor
public final class EditDesk {
    let store = EditorStore()
    public init() {}
    /// The workspace keeps the editor mounted while other rooms are in front, so returning to Edit
    /// does not rebuild the library, viewer, inspector and timeline.
    public func workspace(active: Bool) -> some View { ClipShadowsRootView(active: active).environmentObject(store) }
    public var settings: some View { EditorSettings().environmentObject(store) }
    public var commands: some Commands { EditorCommands(store: store) }
    public var busy: Bool { store.busy }
    /// A copy into the project, which Quit may wait for. Exports and tools need the user's decision.
    public var importing: Bool { store.isImporting }
    public func cancelImport() { store.importTask?.cancel() }
    public var exporting: Bool { store.isExporting || store.isProcessingTool }
    public var projectID: UUID { store.project.id }
    public var name: String { store.project.name }
#if DEBUG
    public func verifyReopen(mediaCount: Int = 3, markers: Int = 0) -> Bool {
        guard flush() else { return false }
        let restored = EditorStore(previewEnabled: false)
        return restored.project.id == projectID && restored.project.mediaPool.count == mediaCount &&
            restored.project.captions.count == 1 && restored.project.clips.count >= mediaCount &&
            restored.project.markers.count == markers
    }
    /// Read-only check after a forced or immediate quit. Every listed media file must exist with the
    /// expected size, every clip must point at listed media and no staging or unlisted copy may remain.
    public func integrityReport(sourceName: String, sourceBytes: Int64) async -> String {
        let sweep = await store.launchCleanup?.value
        let fm = FileManager.default
        let pool = store.project.mediaPool
        let ids = Set(pool.map(\.id))
        var missing = 0, wrongSize = 0
        for media in pool {
            let path = store.mediaDir.appendingPathComponent(media.relativePath).path
            guard let size = (try? fm.attributesOfItem(atPath: path))?[.size] as? Int64 else { missing += 1; continue }
            if media.name == sourceName && size != sourceBytes { wrongSize += 1 }
        }
        let names = (try? fm.contentsOfDirectory(atPath: store.mediaDir.path)) ?? []
        let listed = Set(pool.map(\.relativePath))
        let partial = names.filter { $0.hasPrefix(".import-") }.count
        let orphans = names.filter { !$0.hasPrefix(".") && !listed.contains($0) }.count
        let dangling = store.project.clips.filter { !ids.contains($0.mediaId) }.count
        return "project=\(projectID) media=\(pool.count) transfers=\(pool.filter { $0.name == sourceName }.count) " +
            "clips=\(store.project.clips.count) captions=\(store.project.captions.count) missing=\(missing) " +
            "wrongSize=\(wrongSize) dangling=\(dangling) partial=\(partial) orphans=\(orphans) " +
            "swept=\(sweep?.removed.count ?? -1) unsaved=\(store.hasUnsavedChanges)"
    }
    public func checkPlayback() async throws -> Double {
        for _ in 0..<100 where !store.canPlayPreview { try await Task.sleep(for: .milliseconds(50)) }
        guard store.canPlayPreview else { throw CocoaError(.fileReadCorruptFile) }
        let muted = store.player.isMuted
        store.player.isMuted = true
        defer { store.pause(); store.player.isMuted = muted }
        store.seek(to: 0)
        store.togglePlay()
        for _ in 0..<100 {
            try await Task.sleep(for: .milliseconds(50))
            let seconds = store.player.currentTime().seconds
            if seconds.isFinite, seconds >= 0.6, store.playhead > 0.4 { return seconds }
        }
        throw CocoaError(.fileReadUnknown)
    }

    public func seekForProbe(to time: Double) -> String {
        store.seek(to: time)
        return store.clock(time)
    }

    /// Build expectations from the sample project, independently of the AX tree.
    public var timelineTargetsForProbe: [(id: UUID, label: String)] {
        let cues = store.project.captions.map {
            ($0.id, "Caption, \(store.clock($0.startTime)), \($0.duration.durationText), \($0.text)")
        }
        return cues + store.project.clips.map {
            ($0.id, "\($0.track.title), \($0.name), \(store.clock($0.timelineStart)), \($0.timelineDuration.durationText)")
        }
    }

    public func focusedForProbe(_ id: UUID) -> Bool {
        if let cue = store.selectedCaption, cue.id == id {
            return store.page == .captions && store.playhead == cue.startTime
        }
        guard let clip = store.selectedClip, clip.id == id else { return false }
        return store.page == .edit && store.playhead == clip.timelineStart
    }

    public func verifyFixture() -> Bool {
        store.showPage(.edit)
        return store.project.mediaPool.count == 2 && store.project.captions.count == 1
    }
#endif
    /// Opens a copy of a project package. Returns the reason if it couldn’t.
    public func openPackage(_ url: URL) async -> String? {
        guard !store.busy else { return "Finish the current task in Edit, then open the project package again." }
        store.errorBanner = nil
        store.openPackage(url)
        await store.toolTask?.value
        return store.errorBanner
    }
    public static func isPackage(_ url: URL) -> Bool {
        url.isFileURL && url.pathExtension.lowercased() == ProjectPackage.fileExtension
    }
    public func pause() { store.pause() }
    public func flush() -> Bool { store.flush() }
    public func saveTransfer() async { await store.saveTransfer() }
    public func chooseFiles() { store.presentImportMediaPanel() }
    public func receive(_ urls: [URL]) async { await store.importFiles(urls, addToTimeline: true) }
    public func caption(_ text: String) { store.addManualCaption(text: text) }
}

struct ClipShadowsRootView: View {
    var active = true
    @EnvironmentObject private var store: EditorStore
    @Environment(\.undoManager) private var undoManager
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("appendImports") private var appendImports = true
    @AppStorage("previewWidth") private var previewWidth = 1280
    @AppStorage("snapEdits") private var snapEdits = true
    @AppStorage("editorAppearance") private var appearance = RoomAppearance.dark
    @State private var isDropTargeted = false
    @FocusState private var timelineFocused: Bool
    @Environment(\.editorDisplay) private var display

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private var panelBackground: AnyShapeStyle {
        reduceTransparency ? AnyShapeStyle(Color(nsColor: .windowBackgroundColor)) : AnyShapeStyle(.regularMaterial)
    }

    @SceneStorage("showLibrary") private var savedLibrary = true
    @SceneStorage("showInspector") private var savedInspector = true

    var body: some View {
        VSplitView {
            HSplitView {
                if store.showLibrary {
                    LibraryPane()
                        .frame(minWidth: 220, idealWidth: 290, maxWidth: 390, maxHeight: .infinity)
                        .background(panelBackground)
                        .accessibilityElement(children: .contain)
                        .accessibilityLabel("Library")
                }
                ViewerPane()
                    .frame(minWidth: 320, maxWidth: .infinity, maxHeight: .infinity)
                    .layoutPriority(1)
                if store.showInspector {
                    InspectorPane()
                        .frame(minWidth: 276, idealWidth: 300, maxWidth: 400, maxHeight: .infinity, alignment: .top)
                        .background(Color(nsColor: .windowBackgroundColor))
                        .accessibilityElement(children: .contain)
                        .accessibilityLabel("Inspector")
                }
            }
            .frame(minHeight: 292, idealHeight: 500, maxHeight: .infinity)
            .layoutPriority(1)
            if store.showTimeline && !store.hasTimeline {
                EmptyTimeline()
            } else if store.showTimeline {
                // VSplitView owns this pane's dimensions. Scrolling to new
                // cuts should not remeasure the library, viewer or inspector.
                Color.clear.overlay { MultiTrackTimelineView() }
                    .frame(minHeight: 264, idealHeight: 306, maxHeight: 520)
                    .focusable()
                    .focusEffectDisabled()
                    .focused($timelineFocused)
                    .overlay(alignment: .top) {
                        if timelineFocused {
                            Rectangle().fill(Color(nsColor: .keyboardFocusIndicatorColor))
                                .frame(height: 2).allowsHitTesting(false).accessibilityHidden(true)
                        }
                    }
                    .simultaneousGesture(TapGesture().onEnded { timelineFocused = true })
            } else {
                TimelineStatus().fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(minWidth: 1040, minHeight: 620)
        .preferredColorScheme(active ? appearance.colorScheme : nil)
        .defaultFocus($timelineFocused, true)
        .task(id: active) { if active { store.speakLaunchProblem() } }
        .navigationTitle(store.project.name)
        .navigationSubtitle("\(store.project.canvas.title) · \(store.project.fps.label)")
        .toolbar { editorToolbar.hidden(!active) }
        .background {
            TypingKeyMonitor(active: active)
            // The inspector key in the other rooms. The menu keeps ⌥⌘2, one of the ⌥⌘1, 2, 3 set.
            Button("Inspector") { store.showInspector.toggle() }
                .keyboardShortcut("i", modifiers: [.option, .command])
                .disabled(!active).opacity(0).allowsHitTesting(false).accessibilityHidden(true)
        }
        .overlay(alignment: .top) { feedback }
        .animation(display.bannerAnimation, value: store.errorBanner)
        .dropDestination(for: URL.self) { urls, _ in
            let files = urls.filter(\.isFileURL)
            guard !files.isEmpty, !store.isImporting else { return false }
            if let package = files.first(where: { $0.pathExtension.lowercased() == ProjectPackage.fileExtension }) {
                guard files.count == 1 else {
                    store.fail("Drop a single project package to open a copy.")
                    return false
                }
                store.openPackage(package)
                return true
            }
            let subs = files.filter { ["srt", "vtt"].contains($0.pathExtension.lowercased()) }
            if let sub = subs.first {
                guard files.count == 1 else {
                    store.fail("Drop one subtitle file at a time, separately from media.")
                    return false
                }
                store.showPage(.captions)
                store.importSubtitles(sub)
            } else {
                Task { await store.importFiles(files, addToTimeline: appendImports) }
            }
            return true
        } isTargeted: { isDropTargeted = $0 }
        .overlay {
            if isDropTargeted {
                RoundedRectangle(cornerRadius: 12)
                    .fill(.tint.opacity(0.10))
                    .stroke(.tint, style: StrokeStyle(lineWidth: 3, dash: [8, 5]))
                    .padding(8)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .onAppear {
            store.attachUndoManager(undoManager)
            store.showLibrary = savedLibrary
            store.showInspector = savedInspector
        }
        .onChange(of: store.showLibrary) { _, value in savedLibrary = value }
        .onChange(of: store.showInspector) { _, value in savedInspector = value }
        .task {
            await Task.yield()
            timelineFocused = true
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { store.autosave() }
        }
        .onDisappear { store.pause(); store.autosave() }
        .onChange(of: active) { _, now in
            if now { timelineFocused = true } else { store.pause(); store.autosave() }
        }
        .onChange(of: appendImports, initial: true) { _, value in store.addOnImport = value }
        .onChange(of: snapEdits, initial: true) { _, value in store.snapping = value }
        .onChange(of: store.snapping) { _, value in snapEdits = value }
        .onChange(of: previewWidth, initial: true) { _, value in
            if store.previewWidth != value { store.previewWidth = value; store.schedulePreviewRebuild() }
        }
        .onChange(of: store.selectedClipId) { _, id in
            if id != nil { timelineFocused = true }
        }
        .onChange(of: store.project.id) { _, _ in
            store.showTimeline = true
            store.page = .edit
            store.showIndex = false
            timelineFocused = true
        }
        .sheet(item: $store.sheet) { choice in
            WorkspaceSheet(choice: choice).environmentObject(store)
        }
        .sheet(item: $store.silenceReview) { review in
            SilenceReviewSheet(review: review).environmentObject(store)
        }
    }

    @ToolbarContentBuilder
    private var editorToolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .navigation) {
            Button { store.showLibrary.toggle() } label: {
                Label(store.showLibrary ? "Hide Library" : "Show Library", systemImage: "sidebar.left")
            }
            .help("Show or hide the library (⌥⌘1)")
            Button { store.sheet = .projects } label: { Label("Projects", systemImage: "folder") }
                .disabled(store.busy).help("Open a project (⌘O)")
        }
        ToolbarItem(placement: .principal) {
            Picker("Workspace", selection: Binding(get: { store.page }, set: { store.showPage($0) })) {
                ForEach(StudioPage.allCases) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .help("Edit, Color or Captions (⌘1, ⌘2, ⌘3)")
        }
        ToolbarItemGroup(placement: .primaryAction) {
            Button { store.presentImportMediaPanel(addToTimeline: store.addOnImport) } label: {
                Label("Import", systemImage: "square.and.arrow.down")
            }
            .help("Import media (⌘I)")
            .disabled(store.isImporting)
            Button { store.showTimeline.toggle() } label: {
                Label(store.showTimeline ? "Hide Timeline" : "Show Timeline", systemImage: "rectangle.bottomthird.inset.filled")
            }
            .help("Show or hide the timeline (⌥⌘3)")
            Button { store.showInspector.toggle() } label: {
                Label(store.showInspector ? "Hide Inspector" : "Show Inspector", systemImage: "sidebar.right")
            }
            .help("Show or hide the inspector (⌥⌘2 or ⌥⌘I)")
        }
        ToolbarItem(placement: .primaryAction) {
            Button { store.sheet = .export } label: {
                Label("Export", systemImage: "square.and.arrow.up").labelStyle(.titleAndIcon)
            }
            .buttonStyle(.borderedProminent)
            .help(store.hasTimeline ? "Export movie (⌘E)" : "Add a clip or caption to export a movie")
            .disabled(!store.hasTimeline || store.busy)
        }
    }

    @ViewBuilder
    private var feedback: some View {
        if let message = store.errorBanner {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .symbolRenderingMode(.multicolor)
                    .accessibilityHidden(true)
                Text(message).textSelection(.enabled).lineLimit(5)
                    .fixedSize(horizontal: false, vertical: true)
                if let recovery = store.errorRecovery {
                    Button(recovery.title) { store.recover(recovery) }
                        .controlSize(.small)
                }
                Button { store.errorBanner = nil } label: {
                    Image(systemName: "xmark").imageScale(.small)
                }
                .buttonStyle(.borderless)
                .keyboardShortcut(.cancelAction)
                .accessibilityLabel("Dismiss")
                .help("Dismiss")
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            .frame(maxWidth: 520)
            .background(panelBackground, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.separator))
            .padding(.top, 8)
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Problem")
            .transition(display.reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
        }
    }
}

struct EditorSettings: View {
    @AppStorage("editorAppearance") private var appearance = RoomAppearance.dark
    @AppStorage("appendImports") private var append = true
    @AppStorage("snapEdits") private var snap = true
    @AppStorage("previewWidth") private var preview = 1280
    @EnvironmentObject private var store: EditorStore

    var body: some View {
        TabView {
            Tab("General", systemImage: "gearshape") {
                Form {
                    Section {
                        RoomAppearance.picker(selection: $appearance)
                    } footer: {
                        Text("System follows the appearance chosen in System Settings.").foregroundStyle(StudioInk.secondary)
                    }
                    Section {
                        Picker("Preview quality", selection: $preview) {
                            Text("Performance (720p)").tag(1280)
                            Text("Detail (1080p)").tag(1920)
                        }
                    } footer: {
                        Text("Affects the viewer only. Exported movies always use the full export size.").foregroundStyle(StudioInk.secondary)
                    }
                }
                .formStyle(.grouped)
            }
            Tab("Editing", systemImage: "timeline.selection") {
                Form {
                    Section {
                        Toggle("Add imported media to the timeline", isOn: $append)
                        Toggle("Snap edits to clips, markers and the playhead", isOn: $snap)
                    } footer: {
                        Text("Press N in the timeline to turn snapping on or off while you work.").foregroundStyle(StudioInk.secondary)
                    }
                }
                .formStyle(.grouped)
            }
            Tab("Library", systemImage: "books.vertical") {
                LibrarySettings()
            }
        }
        .frame(width: 520, height: 330)
        .preferredColorScheme(appearance.colorScheme)
    }
}

struct LibrarySettings: View {
    @EnvironmentObject private var store: EditorStore
    @State private var size: Int64?
    @State private var checked = 0
    @State private var trashPrompt: TrashPrompt?

    var body: some View {
        Form {
            Section {
                LabeledContent("Location") {
                    Text(store.library?.directory.path(percentEncoded: false) ?? "Unavailable")
                        .textSelection(.enabled)
                        .truncationMode(.middle)
                        .lineLimit(2)
                }
                Button("Show Library in Finder") {
                    if let folder = store.library?.directory { NSWorkspace.shared.activateFileViewerSelecting([folder]) }
                }
                .disabled(store.library == nil)
                LabeledContent("Size", value: size.map { ByteCountFormatter.string(fromByteCount: $0, countStyle: .file) } ?? "Checking…")
                Button("Move Unused Media to Trash…") {
                    Task { trashPrompt = await .unusedMedia(in: store) }
                }
                .disabled(store.library == nil || store.busy)
                .help("Media stays while a project, its previous save or Undo needs it")
            } footer: {
                Text("Back up this folder to keep your projects and imported media. Shadow Studio clears unfinished work files at launch.").foregroundStyle(StudioInk.secondary)
            }
            Section {
                Toggle("Remember latest movie exports", isOn: Binding(
                    get: { store.rememberMovieExports },
                    set: { store.setRememberMovieExports($0) }))
            } footer: {
                Text("Keep output paths for up to 20 projects on this Mac. Turning this off clears the shortcuts and leaves your files in place.").foregroundStyle(StudioInk.secondary)
            }
        }
        .formStyle(.grouped)
        .task(id: checked) {
            guard let library = store.library else { size = 0; return }
            let scan = Task.detached(priority: .utility) { library.size() }
            let total = await withTaskCancellationHandler { await scan.value } onCancel: { scan.cancel() }
            if !Task.isCancelled { size = total }
        }
        .trashPrompt($trashPrompt) { checked += 1 }
    }
}
