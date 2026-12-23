import SwiftUI
import StudioKit
import UniformTypeIdentifiers
import VideoShadowsCore

public struct SettingsView: View {
    @Bindable var model: AppModel
    @SceneStorage("settingsTab") private var tab = "general"

    public init(model: AppModel) { self.model = model }

    public var body: some View {
        TabView(selection: $tab) {
            GeneralSettings(model: model).tabItem { Label("General", systemImage: "gearshape") }.tag("general")
            DownloadSettings(model: model).tabItem { Label("Downloads", systemImage: "arrow.down.circle") }.tag("downloads")
            TranscriptionSettings(model: model).tabItem { Label("Transcription", systemImage: "text.quote") }.tag("transcription")
            BackgroundSettings(model: model).tabItem { Label("Background Queue", systemImage: "clock.arrow.circlepath") }.tag("background")
            ToolsSettings(model: model).tabItem { Label("Tools", systemImage: "wrench.and.screwdriver") }.tag("tools")
            PrivacySettings(model: model).tabItem { Label("Privacy", systemImage: "hand.raised") }.tag("privacy")
            AdvancedSettings(model: model).tabItem { Label("Advanced", systemImage: "gearshape.2") }.tag("advanced")
        }
        .frame(width: 560)
        .frame(minHeight: 420, idealHeight: 560)
        .preferredColorScheme(model.appearance.colorScheme)
    }
}

struct GeneralSettings: View {
    @Bindable var model: AppModel

    var body: some View {
        Form {
            Section {
                RoomAppearance.picker(selection: Binding(get: { model.appearance }, set: { value in
                    model.theme = value.code
                    Task { await model.setSetting("theme", .string(value.code)) }
                }))
                Toggle("Notify me when downloads finish", isOn: Binding(get: { model.notifications }, set: { value in
                    Task { await model.setNotifications(value) }
                }))
                Toggle("Start due downloads automatically while open", isOn: Binding(get: { model.autoRun }, set: { value in
                    model.autoRun = value
                    Task { await model.setSetting("auto_run", .bool(value)) }
                }))
            }
            Section("Library") {
                LabeledContent("Library database") {
                    Text(model.hello?.database ?? "—").lineLimit(2).truncationMode(.middle).textSelection(.enabled)
                }
                if let migration = model.hello?.migration, migration.status == "migrated" || migration.status == "already-migrated" {
                    LabeledContent("Moved from VideoBot", value: "Yes — the original VideoBot folder was left untouched")
                }
                LabeledContent("Engine", value: model.hello.map { "Version \($0.engineVersion)" } ?? "Not running")
            }
            Section {
                Link("Shadow Studio Help", destination: StudioSupport.guide)
                Link("View Shadow Studio Releases", destination: StudioSupport.releases)
            }
        }
        .formStyle(.grouped)
    }
}

struct DownloadSettings: View {
    @Bindable var model: AppModel
    @State private var newPreset = ""
    @State private var naming = false
    @State private var confirmDelete: String?

    var body: some View {
        Form {
            Section("Presets") {
                Picker("Apply preset", selection: Binding(get: { "" }, set: { if !$0.isEmpty { model.applyProfile($0) } })) {
                    Text("Choose…").tag("")
                    ForEach(model.profiles.keys.sorted(), id: \.self) { Text($0).tag($0) }
                }
                HStack {
                    Button("Save Current Settings as Preset…") { naming = true }
                    Spacer()
                    Menu("Delete Preset") {
                        ForEach(model.profiles.keys.sorted(), id: \.self) { name in
                            Button(name, role: .destructive) { confirmDelete = name }
                        }
                    }
                    .fixedSize()
                    .disabled(model.profiles.isEmpty)
                }
            }
            OutputOptionsForm(options: $model.options) {
                Panels.chooseFolder(message: "Choose where downloads are saved.") { url in
                    model.options.destination = url.path
                    Task { await model.saveOptions() }
                }
            }
            LimitsForm(options: $model.options)
        }
        .formStyle(.grouped)
        .onChange(of: model.options) {
            Task { await model.saveOptions() }
        }
        .alert("Save Preset", isPresented: $naming) {
            TextField("Name", text: $newPreset)
            Button("Save") {
                let name = newPreset
                newPreset = ""
                Task { await model.saveProfile(name) }
            }
            Button("Cancel", role: .cancel) { newPreset = "" }
        } message: {
            Text("Presets keep output and limit settings. Sign-in details are never saved.")
        }
        .confirmationDialog("Delete the preset “\(confirmDelete ?? "")”?", isPresented: Binding(get: { confirmDelete != nil }, set: { if !$0 { confirmDelete = nil } }), titleVisibility: .visible) {
            Button("Delete Preset", role: .destructive) {
                if let name = confirmDelete { Task { await model.deleteProfile(name) } }
                confirmDelete = nil
            }
        }
    }
}

struct TranscriptionSettings: View {
    @Bindable var model: AppModel

    var body: some View {
        Form {
            Section {
                LabeledContent("Apple Metal model") {
                    HStack {
                        Text(model.metalModel.isEmpty ? "None" : URL(fileURLWithPath: model.metalModel).lastPathComponent)
                            .foregroundStyle(StudioInk.secondary)
                        Button("Choose…") {
                            Panels.chooseFile(types: [UTType(filenameExtension: "bin") ?? .data], message: "Choose a whisper.cpp GGML model (.bin).") { url in
                                model.metalModel = url.path
                                Task { await model.setSetting("metal_model", .string(url.path)) }
                            }
                        }
                        if !model.metalModel.isEmpty {
                            Button("Clear") {
                                model.metalModel = ""
                                Task { await model.setSetting("metal_model", "") }
                            }
                        }
                    }
                }.controlRow()
            } header: {
                Text("Speech to text")
            } footer: {
                Text("Transcription runs on this Mac. Without a Metal model, Shadow Studio uses faster-whisper on the CPU; models download only when you allow it in the player.").formFooter()
            }
            Section("Search") {
                Text("Search every transcript from Transcripts in the sidebar (⌘5). Whole-word search uses an index and stays fast on large libraries.")
                    .foregroundStyle(StudioInk.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

struct BackgroundSettings: View {
    @Bindable var model: AppModel
    @State private var watchURL = ""
    @State private var minutes = 360

    var body: some View {
        Form {
            Section {
                Toggle("Keep downloading when Shadow Studio is closed", isOn: Binding(get: { model.background?.enabled ?? false }, set: { value in
                    Task { await model.setBackground(value) }
                }))
                .disabled(model.background?.legacyActive == true || model.background?.available == false)
            } header: {
                Text("Background queue")
            } footer: {
                Text(Self.explanation(model.background)).formFooter()
            }
            if model.background?.legacyActive == true {
                Section {
                    InkLabel(text: "VideoBot’s background queue is still on. Only one can run.")
                    Button("Turn Off VideoBot’s Background Queue") { Task { await model.disableLegacyBackground() } }
                } footer: {
                    Text("This unloads VideoBot’s task. Its files are left in place.").formFooter()
                }
            }
            Section {
                ForEach(model.watches) { watch in
                    LabeledContent {
                        Button("Remove", role: .destructive) { Task { await model.removeWatch(watch.url) } }
                    } label: {
                        Text(watch.url).lineLimit(1).truncationMode(.middle)
                        Text("Every \(Self.interval(watch.minutes))").foregroundStyle(StudioInk.secondary)
                    }.controlRow()
                }
                VStack(alignment: .leading, spacing: 8) {
                    TextField("Address", text: $watchURL, prompt: Text("Channel or playlist address"))
                        .labelsHidden()
                    HStack {
                        Picker("Check every", selection: $minutes) {
                            Text("Hour").tag(60)
                            Text("6 hours").tag(360)
                            Text("Day").tag(1440)
                            Text("Week").tag(10080)
                        }
                        .fixedSize()
                        Spacer()
                        Button("Add Source") {
                            let url = watchURL
                            Task { if await model.addWatch(url: url, minutes: minutes) { watchURL = "" } }
                        }
                        .disabled(watchURL.isEmpty || model.watches.count >= 25)
                    }
                }
            } header: {
                Text("Watched sources")
            } footer: {
                Text("New items from up to 25 public sources are queued with your current download settings. Needs the background queue.").formFooter()
            }
        }
        .formStyle(.grouped)
        .task { await model.refreshBackground() }
    }

    static func explanation(_ status: BackgroundStatus?) -> String {
        status?.available == false
            ? "This is a test copy of Shadow Studio. It can’t turn the background queue on or off. If the installed app’s queue is on, it stays on."
            : "A small background task starts waiting and scheduled downloads and checks watched sources. While the queue is paused it downloads nothing. It only works when Shadow Studio is in the Applications folder."
    }

    static func interval(_ minutes: Int) -> String {
        minutes % 1440 == 0 ? "\(minutes / 1440) day\(minutes == 1440 ? "" : "s")" : minutes % 60 == 0 ? "\(minutes / 60) hour\(minutes == 60 ? "" : "s")" : "\(minutes) minutes"
    }
}

struct ToolsSettings: View {
    @Bindable var model: AppModel

    var body: some View {
        Form {
            Section {
                ForEach(["ffmpeg", "ffprobe", "deno", "node"], id: \.self) { name in
                    LabeledContent {
                        if let path = model.tools?.path(name) {
                            Text(path).foregroundStyle(StudioInk.secondary).lineLimit(1).truncationMode(.middle).textSelection(.enabled)
                        } else {
                            Text("Not found").foregroundStyle(StudioInk.secondary)
                        }
                    } label: {
                        Label {
                            Text(name)
                        } icon: {
                            Image(systemName: model.tools?.path(name) != nil ? "checkmark.circle.fill" : (["ffmpeg", "ffprobe"].contains(name) ? "xmark.circle.fill" : "minus.circle"))
                                .foregroundStyle(model.tools?.path(name) != nil ? .green : (["ffmpeg", "ffprobe"].contains(name) ? .red : .secondary))
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            } header: {
                Text("Helper tools")
            } footer: {
                Text("FFmpeg and ffprobe are required for downloading, clipping and checks. Deno or Node lets some sites be read correctly.").formFooter()
            }
            if let tools = model.tools, !tools.missing.isEmpty {
                Section("How to fix") {
                    Text("Install FFmpeg with Homebrew by running this in Terminal:")
                    Text("brew install ffmpeg").font(.body.monospaced()).textSelection(.enabled)
                    Text("Or download FFmpeg and ffprobe for Apple silicon, put them in one folder, and choose that folder below.")
                        .foregroundStyle(StudioInk.secondary)
                    Link("FFmpeg downloads", destination: URL(string: "https://ffmpeg.org/download.html#build-mac")!)
                }
            }
            Section {
                LabeledContent("Tools folder") {
                    HStack {
                        Text(model.toolPath.isEmpty ? "Automatic" : model.toolPath).foregroundStyle(StudioInk.secondary).lineLimit(1).truncationMode(.middle)
                        Button("Choose…") {
                            Panels.chooseFolder(message: "Choose the folder that contains ffmpeg and ffprobe.") { url in
                                model.toolPath = url.path
                                Task { await model.setSetting("tool_path", .string(url.path)) }
                            }
                        }
                        if !model.toolPath.isEmpty {
                            Button("Use Automatic") {
                                model.toolPath = ""
                                Task { await model.setSetting("tool_path", "") }
                            }
                        }
                    }
                }.controlRow()
                Button("Check Again") { Task { await model.runDiagnostics() } }
            } footer: {
                Text("Automatic looks in Homebrew, /usr/local/bin, ~/.local/bin and ~/.deno/bin.").formFooter()
            }
        }
        .formStyle(.grouped)
        .task { await model.refreshTools() }
    }
}

struct PrivacySettings: View {
    @Bindable var model: AppModel

    var body: some View {
        Form {
            Section {
                Picker("Use cookies from", selection: $model.auth.cookieBrowser) {
                    Text("No browser").tag("")
                    ForEach(SessionAuth.browsers.dropFirst(), id: \.self) { Text($0.capitalized).tag($0) }
                }
                LabeledContent("Cookie file") {
                    HStack {
                        Text(model.auth.cookieFile.isEmpty ? "None" : URL(fileURLWithPath: model.auth.cookieFile).lastPathComponent).foregroundStyle(StudioInk.secondary)
                        Button("Choose…") {
                            Panels.chooseFile(types: [.plainText, .text, .data], message: "Choose a Netscape-format cookies.txt file.") { model.auth.cookieFile = $0.path }
                        }
                        if !model.auth.cookieFile.isEmpty { Button("Clear") { model.auth.cookieFile = "" } }
                    }
                }.controlRow()
            } header: {
                Text("Sign-in for this session")
            } footer: {
                Text("Only needed for videos you can watch when signed in. These choices last until you quit and are never saved, logged or put in presets. Reading Safari cookies may need Full Disk Access.").formFooter()
            }
            if model.auth.cookieBrowser == "safari" {
                Section {
                    Link("Open Full Disk Access Settings", destination: URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles")!)
                }
            }
            Section("What stays on this Mac") {
                Text("Downloads, checksums, transcripts and your library stay on this Mac. Import contacts the sites you inspect, download from or watch, anything those pages load, such as embedded players, and the hosts of preview images. It downloads a speech model only when you allow it. Other rooms have their own connections.")
                    .foregroundStyle(StudioInk.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

struct AdvancedSettings: View {
    @Bindable var model: AppModel

    var body: some View {
        Form {
            Section("Backup") {
                Button("Back Up Library…") {
                    Panels.save(name: "Import Backup \(Date().formatted(.iso8601.year().month().day())).sqlite3", types: [.data], message: "Saves the queue, library index, presets and settings.") { url in
                        Task { await model.backup(to: url) }
                    }
                }
                RestoreBackupButton(model: model)
                Button("Import Downloaded Bundles…") {
                    Panels.chooseFolder(prompt: "Import", message: "Choose a folder of Import, VideoShadows or VideoBot downloads. Only verified ones are added.") { url in
                        Task { await model.importBundles(from: url) }
                    }
                }
            }
            Section("Library export") {
                Button("Export Library List…") {
                    Panels.save(name: "Import Library.csv", types: [.commaSeparatedText, .json], message: "CSV or JSON. Source addresses are shortened and sign-in details are removed.") { url in
                        Task { await model.exportLibrary(to: url) }
                    }
                }
            }
            Section {
                Button("Run Diagnostics") { Task { await model.runDiagnostics() } }
                if let report = model.diagnosticsReport {
                    Text(report.description).font(.caption.monospaced()).textSelection(.enabled).lineLimit(12)
                }
                Button("Review Support Report…") { Task { await model.prepareSupportReport() } }
                    .sheet(item: $model.supportReport) { SupportReportSheet(model: model, report: $0) }
            } header: {
                Text("Diagnostics")
            } footer: {
                Text("Import removes the cookies, passwords and full web addresses it recognizes. Check the report before you share it.").formFooter()
            }
        }
        .formStyle(.grouped)
    }
}

/// The complete report, before it is written anywhere.
struct SupportReportSheet: View {
    var model: AppModel
    var report: SupportReport

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Support Report").font(.headline)
            Text("This is everything the file will contain. Check it before you save or share it.")
                .foregroundStyle(StudioInk.secondary)
            ScrollView {
                Text(report.text)
                    .font(.caption.monospaced())
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
            }
            .background(Color(nsColor: .textBackgroundColor))
            .accessibilityLabel("Report contents")
            HStack {
                Spacer()
                Button("Cancel", role: .cancel) { model.supportReport = nil }
                    .keyboardShortcut(.cancelAction)
                Button("Save…") {
                    Panels.save(name: "Import Support Report.json", types: [.json], message: "You can attach this file to a bug report.") { url in
                        Task { await model.save(report, to: url) }
                    }
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 560, height: 420)
    }
}

/// Used in Settings and beside the message about a library that could not be opened.
struct RestoreBackupButton: View {
    var model: AppModel
    @State var source: URL?

    var body: some View {
        Button("Restore Backup…") {
            Panels.chooseFile(types: [.data], message: "Choose an Import library backup.") { source = $0 }
        }
        .disabled(model.switchingLibrary || !model.engineState.isRunning)
        .confirmationDialog("Use “\(source?.lastPathComponent ?? "")” as your Import library?",
                            isPresented: Binding(get: { source != nil }, set: { if !$0 { source = nil } }),
                            titleVisibility: .visible, presenting: source) { backup in
            Button("Use This Library") { Task { await model.useBackup(backup) } }
            Button("Save a Separate Copy…") {
                Panels.save(name: "Restored.sqlite3", types: [.data], message: "Choose where to put the restored copy. Your current library is not changed.") { target in
                    Task { await model.restoreBackup(backup, to: target) }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("Import restarts and running downloads stop. Your current library is kept in a separate folder.")
        }
    }
}

/// First launch: one short welcome and a tool check, then straight to Discover.
struct OnboardingView: View {
    @Bindable var model: AppModel
    let focusEntry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 16) {
                Image(nsImage: NSApp?.applicationIconImage ?? NSImage())
                    .resizable().frame(width: 48, height: 48)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Welcome to Import").font(.title2).bold()
                    Text("Save videos you’re allowed to keep, with checksums, source details and local transcripts.")
                        .foregroundStyle(StudioInk.secondary)
                }
            }
            if let migration = model.hello?.migration, migration.status == "migrated" {
                Label {
                    Text("Your VideoBot library was copied over. The original is untouched.")
                } icon: {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                }
            }
            GroupBox {
                VStack(alignment: .leading, spacing: 8) {
                    if let tools = model.tools {
                        if tools.missing.isEmpty {
                            Label {
                                Text("FFmpeg is installed. You’re ready to go.")
                            } icon: {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                            }
                        } else {
                            Label {
                                Text("Shadow Studio needs FFmpeg to download and clip.")
                            } icon: {
                                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                            }
                            Text("Run “brew install ffmpeg” in Terminal, or choose a folder with ffmpeg and ffprobe in Settings › Tools.")
                                .font(.callout).foregroundStyle(StudioInk.secondary)
                            HStack {
                                Button("Copy Command") { model.copyToPasteboard("brew install ffmpeg") }
                                Button("Check Again") { Task { await model.refreshTools() } }
                            }
                        }
                    } else {
                        ProgressView("Checking tools…").controlSize(.small)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(8)
            }
            Text("Paste a link above and choose Inspect (⌘↩). Use ⌘L for a single address.")
            HStack {
                Button("Paste from Clipboard") { model.pasteURLs() }
                Spacer()
                Button("Get Started") {
                    Task { await model.completeOnboarding() }
                    focusEntry()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(20)
        .frame(maxWidth: 520)
    }
}
