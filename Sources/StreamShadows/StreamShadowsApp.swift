import SwiftUI
import AppKit
import Combine

@MainActor
public final class BroadcastDesk {
    let model: StreamViewModel
    public init(model: StreamViewModel) { self.model = model }
    public convenience init() {
#if DEBUG
        if ProcessInfo.processInfo.environment["STUDIO_PROBE"] != nil {
            self.init(model: .isolatedPreview())
            return
        }
#endif
        self.init(model: StreamViewModel())
    }
#if DEBUG
    package var safeToSnapshot: Bool { model.safeToSnapshot }
    /// The name of the isolated preview's settings. macOS keeps their file in the account's own Preferences
    /// folder, so the script that started the app has to remove it.
    package var previewSettings: String? {
        guard let field = class_getInstanceVariable(UserDefaults.self, "_identifier_"),
              let name = object_getIvar(model.defaults, field) as? String else { return nil }
        return name.hasPrefix("studio.preview.") ? name : nil
    }
#endif
    private var monitor: AnyCancellable?
    public func observeStatus(_ receive: @escaping @MainActor (MenuBarStatus) -> Void) {
        receive(model.menuBarStatus)
        // The meter and preview have independent update rates. Publish only changes
        // of state to the app scene and read them after the model has updated.
        monitor = model.objectWillChange
            .throttle(for: .milliseconds(100), scheduler: DispatchQueue.main, latest: true)
            .map { [weak model] in model?.menuBarStatus ?? .idle }
            .removeDuplicates().sink { receive($0) }
    }
    public func menu(show: @escaping @MainActor () -> Bool) -> some View {
        BroadcastMenu(model: model, show: show)
    }
    public var workspace: some View { BroadcastRoom(model: model) }
    public var commands: some Commands { BroadcastCommands(viewModel: model) }
    public var settings: some View { SettingsView(model: model) }
    public var active: Bool { model.isEncodingActive || model.schedule != nil || model.recovering || model.replaySaving }
    public var latest: URL? { model.lastRecordingURL }
    public func shutdown() async { await model.shutdown() }
}

private struct BroadcastMenu: View {
    @ObservedObject var model: StreamViewModel
    let show: @MainActor () -> Bool
    var body: some View {
        if let problem = model.menuBarProblem { Text(problem) }
        if let schedule = model.schedule {
            Button(schedule.running ? "Cancel Automatic Stop" : "Cancel Schedule", action: model.cancelSchedule)
        }
        if model.replayActive {
            Button("Save Replay", action: model.saveReplay).disabled(model.replaySaving)
            Button("Stop Replay Buffer", action: model.toggleReplay)
        }
        if model.recordingState.isRecording || model.recordingState.isPaused {
            Button(model.recordingState.isPaused ? "Resume Recording" : "Pause Recording", action: model.togglePauseRecording)
            Button("Stop Recording", action: model.stopRecording)
        }
        if model.streamState.isLive {
            Button("Stop Streaming…") { model.requestMenuStop(show: show) }
        }
    }
}

private struct BroadcastCommands: Commands {
    @ObservedObject var viewModel: StreamViewModel
    var body: some Commands {
            CommandGroup(replacing: .newItem) {
                Button("Show Recording Library") {
                    viewModel.revealStudio?()
                    viewModel.studioTool = .library
                }
                .keyboardShortcut("o", modifiers: [.command, .shift])
                Button("Open Recordings Folder", action: viewModel.openRecordingsFolder)
                Button("Show Last Recording in Finder") {
                    if let url = viewModel.lastRecordingURL { NSWorkspace.shared.activateFileViewerSelecting([url]) }
                }
                .disabled(viewModel.lastRecordingURL == nil)
            }
            CommandGroup(before: .toolbar) {
                Button(viewModel.inspectorVisible ? "Hide Inspector" : "Show Inspector", action: viewModel.toggleInspector)
                    .keyboardShortcut("i", modifiers: [.command, .option])
                Button(viewModel.mixerCollapsed || viewModel.isFocusPreview ? "Expand Mixer" : "Collapse Mixer",
                       action: viewModel.toggleMixer)
                    .keyboardShortcut("m", modifiers: [.command, .control])
                Button(viewModel.isFocusPreview ? "Exit Focus" : "Focus Preview") {
                    viewModel.isFocusPreview.toggle()
                }
                .keyboardShortcut("f", modifiers: [.command, .shift])
                Button(viewModel.guidesVisible ? "Hide Preview Guides" : "Show Preview Guides") { viewModel.guidesVisible.toggle() }
                    .keyboardShortcut("g", modifiers: [.command, .shift])
                Button(viewModel.isPreviewManuallyPaused ? "Resume Preview" : "Pause Preview", action: viewModel.togglePreviewPaused)
                Button("Reset Workspace Layout") { viewModel.runQuickAction(.resetLayout) }
                Divider()
            }
            CommandGroup(after: .help) {
                Divider()
                Button("Keyboard Shortcuts") { viewModel.showSettings(.shortcuts) }
            }
            CommandMenu("Studio") {
                Button("Quick Actions…") {
                    if !viewModel.showsCommands { viewModel.revealStudio?() }
                    viewModel.showsCommands.toggle()
                }
                    .keyboardShortcut("k")
                    .disabled(viewModel.studioTool != nil || viewModel.shuttingDown)
                Divider()
                ForEach(StudioTool.allCases.filter { SettingsTab(tool: $0) == nil && $0 != .library }) { tool in
                    Button(tool.rawValue + "…") {
                        viewModel.revealStudio?()
                        viewModel.studioTool = tool
                    }
                        .keyboardShortcut(tool.menuShortcut)
                }
                Divider()
                Button("Save Preview as PNG…", action: viewModel.exportPreview)
                    .keyboardShortcut("e", modifiers: [.command, .shift])
                    .disabled(viewModel.captureSetupIssue != nil || viewModel.savingPreview)
            }
            CommandMenu("Broadcast") {
                Button(viewModel.replayActive ? "Stop Replay Buffer" : "Start Replay Buffer", action: viewModel.toggleReplay)
                    .disabled(viewModel.replayStopping)
                Button("Save Replay", action: viewModel.saveReplay)
                    .keyboardShortcut("s", modifiers: [.command, .shift])
                    .disabled(!viewModel.replayActive || viewModel.replaySaving)
                Divider()
                Button(viewModel.recordMenuTitle) {
                    viewModel.toggleRecording()
                }
                .keyboardShortcut("r", modifiers: [.command, .shift])
                .disabled(viewModel.recordingState == .stopping || (!viewModel.recordingState.isActive && !viewModel.canStartRecording))

                Button(viewModel.recordingState.isPaused ? "Resume Recording" : "Pause Recording") {
                    viewModel.togglePauseRecording()
                }
                .keyboardShortcut("p", modifiers: [.command, .shift])
                .disabled(!(viewModel.recordingState.isRecording || viewModel.recordingState.isPaused))

                Divider()

                Button(viewModel.streamMenuTitle(showDuration: false)) {
                    if viewModel.requestStreamToggle() { viewModel.revealStudio?() }
                }
                .keyboardShortcut("l", modifiers: [.command, .shift])
                .disabled(viewModel.streamMenuDisabled)

                Divider()

                Button(viewModel.screenTargetMode == .display ? "Switch to Single Window" : "Switch to Full Screen") {
                    viewModel.toggleScreenTargetMode()
                }
                .keyboardShortcut("t", modifiers: [.command, .shift])
                .disabled(!viewModel.sourceMode.usesScreen)

                Button("Cycle Display") {
                    viewModel.cycleDisplay()
                }
                .keyboardShortcut("d", modifiers: [.command, .shift])
                .disabled(!viewModel.sourceMode.usesScreen || viewModel.displays.count < 2)

                Button("Refresh Displays & Windows") {
                    Task { await viewModel.refreshScreenSources() }
                }
                .keyboardShortcut("u", modifiers: [.command, .shift])
                .disabled(viewModel.refreshingScreenSources)

                Divider()

                Button(viewModel.micAudioMuted ? "Unmute Microphone" : "Mute Microphone") {
                    viewModel.micAudioMuted.toggle()
                }
                .keyboardShortcut("m", modifiers: [.command, .shift])


                Divider()

                ForEach(Array(viewModel.scenes.prefix(9).enumerated()), id: \.element.id) { index, scene in
                    Button("Scene: \(scene.name)") {
                        viewModel.applyScene(scene)
                    }
                    .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: [.command])
                }
            }
    }
}

private extension StudioTool {
    var menuShortcut: KeyboardShortcut? {
        switch self {
        case .preflight: KeyboardShortcut("b", modifiers: [.command, .shift])
        case .library: KeyboardShortcut("o", modifiers: [.command, .shift])
        default: nil
        }
    }
}


private struct BroadcastRoom: View {
    @ObservedObject var model: StreamViewModel
    var body: some View {
        StudioWindow(viewModel: model)
            .preferredColorScheme(model.studioAppearance.colorScheme)
            .frame(minWidth: 900, minHeight: 640)
            .task { await model.bootstrap() }
    }
}
