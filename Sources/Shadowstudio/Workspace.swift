import SwiftUI
import Combine
import StudioKit
import AppKit
import ClipShadows
import SnapShadows
import VideoShadows
import VideoShadowsUI
import WireShadows
import VoiceShadows
import StreamShadows

enum Room: String, CaseIterable, Identifiable {
    case capture = "Capture", download = "Import", wire = "Wire", voice = "Voice", edit = "Edit", stream = "Stream"
    var id: String { rawValue }
    private var presentation: (symbol: String, action: String, guidance: String) {
        switch self {
        case .capture: ("viewfinder", "Add Latest Capture", "Save a capture first. Clipboard-only screenshots stay private.")
        case .download: ("square.and.arrow.down", "Add Selected Download", "Select one completed download in the Library.")
        case .wire: ("newspaper", "Add Headline as Caption", "Select a story in the reader.")
        case .voice: ("mic", "Add Selected Voice Clip", "Select an available take in Clips.")
        case .edit: ("scissors", "Import Files…", "Choose files from this Mac.")
        case .stream: ("dot.radiowaves.left.and.right", "Add Last Recording", "Finish a recording before adding it to the timeline.")
        }
    }

    var symbol: String { presentation.symbol }
    var action: String { presentation.action }
    var guidance: String { presentation.guidance }
}

/// The lifetime of each controller belongs to the workspace, not a particular tab.
/// Do not start the media engine, audio hardware or the news library at editor launch.
@MainActor
final class Workspace: ObservableObject {
    @Published private(set) var room: Room = .edit
    @Published var issue: String? {
        didSet { if let issue { support.add(room, issue) } }
    }
    @Published private(set) var transferring = false
    @Published private(set) var closing = false
    let editor = EditDesk()
    private(set) var capture: CaptureDesk?
    private(set) var downloads: ImportDesk?
    private(set) var news: NewsDesk?
    @Published private(set) var showWireMenu = false
    @Published private(set) var broadcastStatus = MenuBarStatus.idle
    var menuVisible: Bool { showWireMenu || broadcastStatus.title != nil }
    private(set) var voice: VoiceDesk?
    private(set) var broadcast: BroadcastDesk?

    private let makeBroadcastDesk: @MainActor () -> BroadcastDesk
    init(makeBroadcastDesk: @escaping @MainActor () -> BroadcastDesk = { BroadcastDesk() }) {
        self.makeBroadcastDesk = makeBroadcastDesk
        collect(editor.supportProblems, from: .edit)
    }

    let support = SupportLog()
    private var problems: Set<AnyCancellable> = []

    /// Banners disappear after a few seconds. Remember the safe part for a support report.
    private func collect(_ source: AnyPublisher<String, Never>, from room: Room) {
        source.sink { [weak self] text in self?.support.add(room, text) }.store(in: &problems)
    }

    /// Nil until the room has been opened. Asking must never load one.
    func supportStatus(of room: Room) -> String? {
        switch room {
        case .capture: capture?.supportStatus
        case .download:
            downloads.map { desk in
                switch desk.model.engineState {
                case .running: "download engine running"
                case .starting: "download engine starting"
                case .restarting: "download engine restarting"
                case .stopped: "download engine stopped"
                case .failed: "download engine failed"
                }
            }
        case .wire: news?.supportStatus
        case .voice: voice?.supportStatus
        case .edit: editor.supportStatus
        case .stream: broadcast?.supportStatus
        }
    }

    /// Capture keeps its settings in its own window. Every other room uses the shared one.
    func showSettings(_ open: () -> Void) {
        if room == .capture {
            capture?.settings()
        } else {
            capture?.hideSettings()
            open()
        }
    }

    /// Readable on a fresh launch. Wire does not have to be opened first.
    var wireGuide: some View { NewsDesk.guide }

    @discardableResult
    func select(_ next: Room) -> Bool {
        guard !transferring, !closing else { return false }
        if next != room && room == .voice && voice?.recording == true {
            issue = "Finish the microphone recording before switching tools."
            return false
        }
        if room == .edit && next != .edit { editor.pause() }
        switch next {
        case .capture:
            if capture == nil {
                capture = CaptureDesk()
                capture?.observeProblems { [weak self] in self?.support.add(.capture, $0) }
            }
        case .download: if downloads == nil { downloads = ImportDesk() }
        case .wire:
            if news == nil {
                let desk = NewsDesk { [weak self] in self?.showWireMenu = $0 }
                news = desk
                collect(desk.supportProblems, from: .wire)
            }
        case .voice:
            if voice == nil {
                let desk = VoiceDesk()
                voice = desk
                collect(desk.supportProblems, from: .voice)
            }
        case .stream:
            if broadcast == nil {
                let desk = makeBroadcastDesk()
                broadcast = desk
                desk.observeStatus { [weak self] in self?.broadcastStatus = $0 }
                collect(desk.supportProblems, from: .stream)
            }
        case .edit: break
        }
        room = next
        return true
    }

    /// A project package opened from Finder. Show Edit first, so its result is never in a hidden room.
    func open(_ url: URL) async {
        guard EditDesk.isPackage(url) else { return }
        guard !transferring, !closing else {
            issue = "Finish the current task, then open the project package again."
            return
        }
        guard select(.edit) else { return }
        if let problem = await editor.openPackage(url) { issue = problem }
    }

    private var transferTask: Task<Void, Never>?

    /// Quit cancels this task, so the copy into Edit either finishes and is saved or is discarded.
    func transfer(capture file: URL? = nil) async {
        // Ignore repeats while the original task owns the copy and its cancellation.
        guard transferTask == nil, !closing, file == nil || room == .capture else { return }
        let source = room
        let task = Task { if room == source { await performTransfer(capture: file) } }
        transferTask = task
        await task.value
        if transferTask == task { transferTask = nil }
    }

    private func performTransfer(capture requested: URL?) async {
        guard !closing, !transferring, !editor.busy else {
            issue = "Finish the current edit or import first."
            return
        }
        if room == .edit { editor.chooseFiles(); return }
        guard voice?.recording != true else {
            issue = "Finish recording before sending a clip."
            return
        }
        let destination = editor.projectID
        let source = room
        transferring = true
        defer { transferring = false }
        do {
            var file: URL?
            switch source {
            case .edit: return
            case .wire:
                guard let headline = news?.headline()?.trimmingCharacters(in: .whitespacesAndNewlines),
                      !headline.isEmpty else { issue = source.guidance; return }
                editor.caption(headline)
                room = .edit
                await editor.saveTransfer()
                return
            case .capture:
                file = capture?.savedCapture(requested)
                if requested != nil && file == nil {
                    issue = "The recent captures changed. Choose the file again."
                    return
                }
            case .download: file = try await downloads?.selection()
            case .voice: file = voice?.selectedAudio()
            case .stream: file = broadcast?.latest
            }
            guard let file, file.isFileURL else { issue = source.guidance; return }
            guard destination == editor.projectID, !editor.busy, !Task.isCancelled else {
                issue = "The destination changed. Check the project before adding your file."
                return
            }
            room = .edit
            await editor.receive([file])
            // Start immediately. A transfer stays active until its save
            // has settled, so Quit can wait without blocking the editor.
            await editor.saveTransfer()
        } catch { issue = error.localizedDescription }
    }

    private var finalized = false
    /// Longest wait for a copy into Edit to unwind after Quit before the user is asked instead.
    static let transferQuitBound: Duration = .seconds(15)

    func quit(_ app: NSApplication, system: Bool) -> NSApplication.TerminateReply {
        NSLog("Quit requested")
        if finalized { return .terminateNow }
        if closing { return .terminateCancel }
        let blocked: String?
        if editor.exporting { blocked = "Wait for the editor or cancel its current task." }
        else if voice?.pendingFileWork == true { blocked = "Wait for Voice to finish saving, importing or exporting audio." }
        else if capture?.pendingFileWork == true { blocked = "Wait for Capture to finish saving, copying or recovering files." }
        else if broadcast?.active == true { blocked = "Finish the broadcast, recording or recovery and cancel pending schedules." }
        else { blocked = nil }
        if let blocked {
            capture?.resumeAfterCancelledQuit()
            explain(blocked)
            return .terminateCancel
        }
        closing = true
        return QuitRequest().begin(system: system, work: {
            guard await self.settleTransfer(),
                  await self.capture?.settleForQuit(poweringOff: system) != false,
                  !Task.isCancelled else { return false }
            // A schedule can start while a stop is being confirmed.
            guard self.broadcast?.active != true, !self.editor.busy, self.editor.flush() else {
                self.explain("Finish any active broadcast or edit and save the current project.")
                return false
            }
            guard self.voice?.shouldQuit() != false, !Task.isCancelled else { return false }
            guard self.broadcast?.active != true, !self.editor.busy,
                  self.capture?.pendingFileWork != true, self.voice?.pendingFileWork != true,
                  self.news?.migrationInProgress != true else {
                self.explain("Finish the current broadcast, edit, capture, Voice operation or Wire library transfer before quitting.")
                return false
            }
            return true
        }, commit: {
            self.news?.shutdown()
            NSLog("Stopping broadcast")
            await self.broadcast?.shutdown()
            NSLog("Stopping downloads")
            await self.downloads?.shutdown()
        }, finish: { saved in
            self.finalized = saved
            if saved {
                NSLog("Shutdown complete")
            } else {
                self.capture?.resumeAfterCancelledQuit()
                self.closing = false
            }
            if system { app.reply(toApplicationShouldTerminate: saved) }
            else if saved { app.terminate(nil) }
        })
    }

    /// A transfer into Edit is a bounded local copy. Quit cancels it and waits for the importer to
    /// commit or discard its copy, then runs the normal checks and saves. A modal alert here would
    /// stall the import on the main actor and leave the app open.
    private func settleTransfer() async -> Bool {
        guard transferring || editor.importing else { return true }
        transferTask?.cancel()
        editor.cancelImport()
        let deadline = ContinuousClock.now + Self.transferQuitBound
        while transferring || editor.importing {
            guard !Task.isCancelled else { return false }
            guard ContinuousClock.now < deadline else {
                explain("The file is still being copied into Edit. Quit again when it finishes.")
                return false
            }
            try? await Task.sleep(for: .milliseconds(20))
        }
        return !Task.isCancelled
    }

    /// A sheet keeps the run loop serving main-actor work, unlike an application-modal alert.
    private func explain(_ text: String) {
        let alert = NSAlert()
        alert.messageText = "Shadow Studio is still working"
        alert.informativeText = text
        alert.addButton(withTitle: "Keep Open")
        if let window = NSApp.windows.first(where: { $0.isVisible && $0.canBecomeMain && $0.attachedSheet == nil }) {
            alert.beginSheetModal(for: window)
        } else {
            alert.runModal()
        }
    }
}

@MainActor final class StudioDelegate: NSObject, NSApplicationDelegate {
    weak var workspace: Workspace?
    private var poweringOff = false

    // A logout can arrive before the lazy Capture controller has ever opened.
    func applicationDidFinishLaunching(_ note: Notification) {
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(willPowerOff), name: NSWorkspace.willPowerOffNotification, object: nil
        )
    }
    @objc private func willPowerOff() { poweringOff = true }

    func applicationShouldTerminate(_ app: NSApplication) -> NSApplication.TerminateReply {
        defer { poweringOff = false }
        return workspace?.quit(app, system: poweringOff) ?? .terminateNow
    }
    func applicationWillTerminate(_ note: Notification) {
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        workspace?.capture?.finish(note)
    }
    func applicationDidBecomeActive(_ note: Notification) { workspace?.capture?.refresh(note) }
    func applicationDidChangeScreenParameters(_ note: Notification) { workspace?.capture?.screens(note) }
}

@main
struct ShadowStudioApp: App {
    @NSApplicationDelegateAdaptor(StudioDelegate.self) private var delegate
    @StateObject private var workspace = Workspace()

    init() { forwardEngineArgumentsIfNeeded() }
    var body: some Scene {
        Window("Shadow Studio", id: "main") {
            StudioSurface(workspace: workspace)
                .onAppear { delegate.workspace = workspace }
#if DEBUG
                .task { await StudioProbe.run(workspace) }
#endif
        }
        .defaultAppStorage(StudioCopy.settings)
        .windowToolbarStyle(.unified)
        .windowResizability(.contentMinSize)
        .defaultSize(width: 1440, height: 880)
        .commands { RoomCommands(workspace: workspace) }
        Settings { StudioPreferences(workspace: workspace).resolvesRoomAppearance() }
            .defaultAppStorage(StudioCopy.settings)
        WindowGroup("Player", for: PlayerRequest.self) { $request in
            if let request, let desk = workspace.downloads {
                PlayerWindow(app: desk.model, request: request).labeledContentStyle(ReadableLabeledContent())
            }
        }
        .defaultSize(width: 1040, height: 640)
        Window("Wire Help", id: "guide") { workspace.wireGuide }
        MenuBarExtra(isInserted: Binding(
            get: { workspace.menuVisible },
            set: { if !$0 && workspace.broadcastStatus.title == nil { workspace.news?.showInMenu = false } }
        )) {
            StudioMenu(workspace: workspace)
        } label: {
            if let title = workspace.broadcastStatus.title {
                Label(title, systemImage: workspace.broadcastStatus.symbol)
                    .accessibilityLabel("Shadow Studio · " + title)
            } else { Image(systemName: "newspaper").accessibilityLabel("Shadow Studio · Wire") }
        }
    }
}

private struct StudioMenu: View {
    @ObservedObject var workspace: Workspace
    @Environment(\.openWindow) private var openWindow

    private func openStream() -> Bool {
        openWindow(id: "main")
        NSApp.activate()
        return workspace.select(.stream)
    }

    var body: some View {
        if workspace.broadcastStatus.title != nil {
            Button("Open Stream") { _ = openStream() }
            workspace.broadcast?.menu(show: openStream)
            if workspace.showWireMenu { Divider() }
        }
        if workspace.showWireMenu {
            workspace.news?.menu { [weak workspace] in workspace?.select(.wire) == true }
        }
    }
}

struct RoomCommands: Commands {
    @ObservedObject var workspace: Workspace
    @Environment(\.openWindow) var openWindow
    @Environment(\.openSettings) private var openSettings
    var body: some Commands {
        CommandGroup(replacing: .appSettings) {
            Button("Settings…") { workspace.showSettings { openSettings() } }.keyboardShortcut(",")
        }
        CommandGroup(replacing: .help) {
            Link("Shadow Studio Help", destination: StudioSupport.guide)
            Link("Release Notes", destination: StudioSupport.changes)
            Link("View Shadow Studio Releases", destination: StudioSupport.releases)
            Link("Report a Problem", destination: StudioSupport.issues)
            Link("Report a Security Problem", destination: StudioSupport.security)
            Button("Save Support Report…") { SupportReport.save(from: workspace) }
            Link("Remove Shadow Studio", destination: StudioSupport.guide.fragment("remove-shadow-studio"))
        }
        CommandMenu("Workspace") {
            ForEach(Array(Room.allCases.enumerated()), id: \.element) { i, item in
                Button(item.rawValue) {
                    openWindow(id: "main")
                    workspace.select(item)
                }
                .keyboardShortcut(KeyEquivalent(Character(String(i + 1))), modifiers: [.command, .option, .control])
            }
            Divider()
            Button(workspace.room.action) { Task { await workspace.transfer() } }
                .keyboardShortcut(.return, modifiers: [.command, .option, .control])
                .disabled(workspace.transferring || workspace.closing)
        }
        if workspace.room == .edit { workspace.editor.commands }
        if workspace.room == .download, let desk = workspace.downloads { desk.commands }
        if workspace.room == .wire, let desk = workspace.news { desk.commands }
        if workspace.room == .voice, let desk = workspace.voice { desk.commands }
        if workspace.room == .stream, let desk = workspace.broadcast { desk.commands }
    }
}

private extension URL {
    func fragment(_ name: String) -> URL { URL(string: "#" + name, relativeTo: self)?.absoluteURL ?? self }
}

private struct WindowCloser: NSViewRepresentable {
    final class Closer: NSView {
        override func viewDidMoveToWindow() {
            guard let window else { return }
            // Let the current view update finish first.
            Task { window.close() }
        }
    }
    func makeNSView(context: Context) -> Closer { Closer() }
    func updateNSView(_ view: Closer, context: Context) {}
}

struct StudioPreferences: View {
    @ObservedObject var workspace: Workspace
    var body: some View {
        switch workspace.room {
        case .edit: workspace.editor.settings
        case .wire: workspace.news?.settings
        case .voice: workspace.voice?.settings
        case .download: workspace.downloads?.settings
        case .stream: workspace.broadcast?.settings
        case .capture:
            // Reached only when this window was open as the room changed. Capture has its own window.
            WindowCloser().frame(width: 320, height: 120)
        }
    }
}
