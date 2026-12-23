import AppKit
import SwiftUI
import AVFoundation
import StudioKit

/// Serializes per-URL file mutations (`save`, `trash`) so rapid double-clicks
/// never race on the same file or trigger a spurious second error alert.
@MainActor
struct FileOperationGate {
    private var active: Set<URL> = []
    var busy: Bool { !active.isEmpty }

    mutating func begin(_ url: URL) -> Bool {
        active.insert(url.standardizedFileURL).inserted
    }

    mutating func end(_ url: URL) {
        active.remove(url.standardizedFileURL)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, AppActions {
    let model: AppModel
    private var status: StatusController?
    private var settings: SettingsWindow?
    private let preview = PreviewWindow()
    private let quickPreview = QuickPreview()
    private var openingRecent: Task<Void, Never>?
    private var fileOps = FileOperationGate()
    private var recoveringUnfinished = false
    private var pendingCopies = 0
    var announcer = StudioAnnouncer()
    /// The app-wide support report listens here.
    var problem: ((String) -> Void)?
    /// Tests answer alerts here instead of blocking on a modal session.
    var present: (NSAlert) -> NSApplication.ModalResponse = { $0.runModal() }

    init(model: AppModel = AppDelegate.makeModel(testing: AppDelegate.isTesting)) {
        self.model = model
        super.init()
    }

    static var isTesting: Bool {
        let env = ProcessInfo.processInfo.environment
#if DEBUG
        // A probe must not register capture shortcuts while the user is working.
        if env["STUDIO_PROBE"] != nil { return true }
#endif
        return env["XCTestConfigurationFilePath"] != nil || env["XCTestSessionIdentifier"] != nil
            || NSClassFromString("XCTestCase") != nil
    }

    static func makeModel(testing: Bool) -> AppModel {
        AppModel(defaults: testing ? EphemeralPreferences() : UserDefaults.standard)
    }

    private var testing: Bool { Self.isTesting }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard !testing else { return }
        model.actions = self
        // The shared application owns the main menu.
        status = StatusController(model: model)
        model.shortcuts.onAction = { [weak self] action in self?.model.execute(action) }
        model.shortcuts.install()
        model.capture.changed = { [weak self] in self?.didChangeCapture() }
        model.capture.willCapture = { [weak self] in self?.status?.hideCaptureUI() }
        model.capture.completed = { [weak self] result, request, warning in
            self?.didFinish(result, request: request, warning: warning)
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(willSleep), name: NSWorkspace.willSleepNotification, object: nil
        )
        NotificationCenter.default.addObserver(self, selector: #selector(deviceRemoved(_:)),
                                               name: AVCaptureDevice.wasDisconnectedNotification, object: nil)
        model.refresh()
        LaunchMetrics.mark("did-finish-launching")
        DispatchQueue.main.async { LaunchMetrics.mark("first-run-loop") }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        if !testing { model.refresh() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { status?.show() }
        return true
    }

    func applicationDidChangeScreenParameters(_ notification: Notification) {
        model.capture.screensChanged()
        model.repeatable = model.selector.repeatableRegion
    }

    @objc private func willSleep() {
        model.capture.interrupt("Recording stopped because the Mac went to sleep.")
    }

    @objc nonisolated private func deviceRemoved(_ notification: Notification) {
        guard let device = notification.object as? AVCaptureDevice, device.hasMediaType(.audio) else { return }
        Task { @MainActor [weak self] in
            guard let self, self.model.capture.request?.mode == .recording,
                  self.model.capture.request?.video.microphone == true,
                  AVCaptureDevice.default(for: .audio) == nil else { return }
            self.model.capture.interrupt("The microphone disconnected.")
        }
    }

    private func didChangeCapture() {
        if model.capture.phase == .preparing {
            status?.dismiss()
            openingRecent?.cancel()
            openingRecent = nil
            settings?.hide()
            preview.close()
            quickPreview.close(animated: false)
        }
        status?.update()
    }

    func didFinish(_ result: Result<CapturedMedia, Error>?, request: CaptureRequest, warning: String?) {
        model.refreshHistory()
        guard let result else { return }
        switch result {
        case .failure(let error): report(error)
        case .success(let media):
            let copy = request.copiesImage && media.isImage
            if copy { pendingCopies += 1 }
            Task { @MainActor [weak self] in
                guard let self else { return }
                defer { if copy { self.pendingCopies -= 1 } }
                var copied = false
                var skipped = false
                if copy {
                    do { try await ImageFile.copy(media.url); copied = true }
                    catch is CancellationError {
                        skipped = true
                    } catch {
                        self.report(error, title: media.isSaved ? "Saved, but couldn’t copy the image"
                                                                : "Couldn’t copy the screenshot")
                    }
                }
                guard !self.model.capture.quitting, self.model.capture.isIdle, self.model.capture.latest == media else { return }
                if skipped {
                    self.inform("Newer clipboard contents kept. Open the panel to copy this screenshot.")
                } else if warning == nil {
                    self.confirm(Self.confirmation(media, copied: copied))
                } else {
                    // The notice below announces this result.
                    self.status?.confirm(Self.confirmation(media, copied: copied))
                }
                switch request.preview {
                case .floating: self.quickPreview.show(media, model: self.model, copied: copied)
                case .window: self.preview.open(media, model: self.model, copied: copied)
                case .none: break
                }
                if let warning { self.notice("Recording stopped and saved", text: warning) }
            }
        }
    }

    static func confirmation(_ media: CapturedMedia, copied: Bool) -> String {
        if !media.isImage { return "Recording saved" }
        if !media.isSaved { return copied ? "Screenshot copied" : "Screenshot ready" }
        return copied ? "Screenshot saved and copied" : "Screenshot saved"
    }

    var pendingFileWork: Bool {
        fileOps.busy || recoveringUnfinished || pendingCopies > 0
            || (model.capture.phase == .saving && model.capture.request?.copiesImage == true)
    }

    func settleForQuit(poweringOff: Bool) async -> Bool {
        guard !pendingFileWork else { return false }
        return await model.capture.settleForQuit(poweringOff: poweringOff) {
            let alert = NSAlert()
            alert.messageText = "Stop recording and quit?"
            alert.informativeText = "Shadow Studio will finish saving the recording before it quits."
            alert.addButton(withTitle: "Stop and Save")
            alert.addButton(withTitle: "Cancel").keyEquivalent = "\u{1b}"
            return alert.runModal() == .alertFirstButtonReturn
        }
    }

    func resumeAfterCancelledQuit() {
        model.capture.resumeAfterCancelledQuit()
    }

    func applicationWillTerminate(_ notification: Notification) {
        model.shortcuts.uninstall()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        NotificationCenter.default.removeObserver(self)
    }

    func dismissPanel() { status?.dismiss() }

    func openSettings(_ section: SettingsSection) {
        dismissPanel()
        if settings == nil { settings = SettingsWindow(model: model) }
        settings?.open(section)
    }

    func hideSettings() { settings?.hide() }

    func openPreview(_ media: CapturedMedia) {
        openingRecent?.cancel()
        openingRecent = nil
        dismissPanel()
        quickPreview.close(animated: false)
        guard checkExists(media) else { return }
        preview.open(media, model: model)
    }

    func openRecent(_ url: URL) {
        dismissPanel()
        openingRecent?.cancel()
        openingRecent = Task { @MainActor in
            do {
                let media = try await MediaInfo.load(url)
                guard !Task.isCancelled, model.capture.isIdle else { return }
                openPreview(media)
            } catch {
                guard !Task.isCancelled, model.capture.isIdle else { return }
                notice("Can’t open the capture",
                       text: "“\(url.lastPathComponent)” may have moved or be damaged. Open the capture folder to look for it.")
                model.refreshHistory()
            }
        }
    }

    /// Moves a clipboard-only screenshot into the capture folder.
    func save(_ media: CapturedMedia) {
        guard !model.capture.quitting, fileOps.begin(media.url) else { return }
        guard checkExists(media) else {
            fileOps.end(media.url)
            return
        }
        let folder = model.preferences.folder
        Task { @MainActor in
            defer { fileOps.end(media.url) }
            do {
                let saved = try await MediaStore().adopt(media, into: folder)
                model.capture.updateLatest(media.url, to: saved)
                quickPreview.replace(media.url, with: saved)
                preview.replace(media.url, with: saved, model: model)
                confirm("Screenshot saved")
                model.refreshHistory()
            } catch { report(error, title: "Couldn’t save the screenshot") }
        }
    }

    /// Moves the file to the Trash, where the user can still put it back. Never deletes outright.
    func trash(_ media: CapturedMedia) {
        guard !model.capture.quitting, fileOps.begin(media.url) else { return }
        guard checkExists(media) else {
            fileOps.end(media.url)
            return
        }
        Task { @MainActor in
            defer { fileOps.end(media.url) }
            do {
                let url = media.url
                try await Task.detached(priority: .userInitiated) {
                    try FileManager.default.trashItem(at: url, resultingItemURL: nil)
                }.value
                model.capture.updateLatest(media.url, to: nil)
                if quickPreview.media?.url == media.url { quickPreview.close() }
                preview.closeIfShowing(media.url)
                confirm("Moved to Trash")
                model.refreshHistory()
            } catch {
                notice("Couldn’t move the capture to the Trash",
                       text: "Check that you can change files in \(media.url.deletingLastPathComponent().lastPathComponent), then try again in Finder.")
            }
        }
    }

    /// Promotes any playable `.partial.mov` files into normal recordings. Unplayable files are never modified.
    func recoverUnfinished() {
        guard !model.capture.quitting, !recoveringUnfinished, model.capture.isIdle else { return }
        let candidates = model.unfinished.filter { $0.pathExtension.lowercased() == "mov" }
        guard !candidates.isEmpty else { return }
        recoveringUnfinished = true
        let naming = FileNaming(model.preferences.values.filenamePattern)
        Task { @MainActor in
            defer { recoveringUnfinished = false }
            let store = MediaStore()
            var recovered: [CapturedMedia] = []
            for url in candidates {
                if let saved = try? await store.recoverUnfinished(url, naming: naming) {
                    recovered.append(saved)
                }
            }
            model.refreshHistory()
            if let last = recovered.last {
                let title = recovered.count == 1 ? "Recovered 1 recording" : "Recovered \(recovered.count) recordings"
                confirm(title)
                if recovered.count == 1 {
                    preview.open(last, model: model)
                }
            } else {
                notice("No playable recordings found",
                       text: "The unfinished files could not be played and were left untouched. Open them in Finder to inspect them.")
            }
        }
    }

    func openFolder() {
        dismissPanel()
        let folder = model.preferences.folder
        Task { @MainActor in
            do {
                try await MediaStore().validate(folder, recording: false)
                if !NSWorkspace.shared.open(folder) { throw CaptureIssue.notWritable }
            } catch { report(error, title: "Can’t open the capture folder") }
        }
    }

    func reveal(_ media: CapturedMedia) {
        dismissPanel()
        quickPreview.close()
        guard checkExists(media) else { return }
        NSWorkspace.shared.activateFileViewerSelecting([media.url])
    }

    private func checkExists(_ media: CapturedMedia) -> Bool {
        guard FileManager.default.isReadableFile(atPath: media.url.path) else {
            notice("File unavailable", text: "The capture may have moved. Check the original folder in Finder.")
            return false
        }
        return true
    }

    func copy(_ media: CapturedMedia) {
        guard media.isImage, checkExists(media) else { return }
        Task { @MainActor in
            do {
                try await ImageFile.copy(media.url)
                confirm("Screenshot copied")
            } catch is CancellationError {
                inform("Clipboard changed · copy skipped")
            } catch { report(error, title: "Couldn’t copy the screenshot") }
        }
    }

    @objc func showAbout() {
        dismissPanel()
        NSApp.activate()
        NSApp.orderFrontStandardAboutPanel(options: [.credits: NSAttributedString(string: "Capture without compromise.\nBy Shadowfetch")])
    }

    /// The menu bar icon changes for two seconds. Say the result as well.
    private func confirm(_ title: String) {
        status?.confirm(title)
        announcer.announce(title)
    }

    private func inform(_ title: String) {
        status?.inform(title)
        announcer.announce(title)
    }

    private func notice(_ title: String, text: String) {
        announcer.announce(title)
        problem?(title)
        NSApp.activate()
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        _ = present(alert)
    }

    func reportCropFailure(_ error: Error) {
        report(error, title: "Couldn’t save the crop")
    }

    private func report(_ error: Error, title: String = "Capture couldn’t finish") {
        announcer.announce(title)
        problem?(title + ". " + error.localizedDescription)
        NSApp.activate()
        let issue = error as? CaptureIssue
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = title
        alert.informativeText = error.localizedDescription
        let action: (() -> Void)?
        if let location = issue?.recoveryURL {
            alert.addButton(withTitle: "Show in Finder")
            action = { NSWorkspace.shared.activateFileViewerSelecting([location]) }
        } else if issue == .screenPermission || issue == .microphonePermission {
            alert.addButton(withTitle: "Open System Settings")
            action = { self.model.permissions.openPrivacy(microphone: issue == .microphonePermission) }
        } else if issue == .unsupportedFormat {
            alert.addButton(withTitle: "Open Settings")
            action = { self.openSettings(.general) }
        } else if issue == .notWritable || issue == .insufficientDisk {
            alert.addButton(withTitle: "Choose Folder…")
            action = { self.model.chooseFolder() }
        } else { action = nil }
        alert.addButton(withTitle: action == nil ? "OK" : "Dismiss")
        if present(alert) == .alertFirstButtonReturn { action?() }
    }

    func showCapturePanel() { status?.show() }
}

@MainActor
public final class CaptureDesk {
    private let delegate = AppDelegate()
    public init() {
        delegate.applicationDidFinishLaunching(Notification(name: NSApplication.didFinishLaunchingNotification))
    }
    public func workspace(addToEdit: @escaping (URL) -> Void) -> some View {
        HStack(spacing: 0) {
            ScrollView { CapturePopover(model: delegate.model, embedded: true) }.frame(width: 360)
            Divider()
            ScrollView {
                RecentCaptures(model: delegate.model, urls: delegate.model.recent, addToEdit: addToEdit)
                    .padding(24)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }.navigationTitle("Capture").onAppear { if !AppDelegate.isTesting { self.delegate.model.refresh() } }
    }
    package var supportStatus: String {
        let unfinished = delegate.model.unfinished.count
        return (delegate.model.capture.isIdle ? "ready" : "capturing") + (unfinished > 0 ? ", \(unfinished) unfinished" : "")
    }
    package func observeProblems(_ receive: @escaping @MainActor (String) -> Void) { delegate.problem = receive }
    package var pendingFileWork: Bool { delegate.pendingFileWork }
    package func settleForQuit(poweringOff: Bool) async -> Bool {
        await delegate.settleForQuit(poweringOff: poweringOff)
    }
    package func resumeAfterCancelledQuit() { delegate.resumeAfterCancelledQuit() }
#if DEBUG
    public func seedSavedImage(_ url: URL) { delegate.model.capture.seedSavedImage(url) }
    public func seedRecentCapture(_ url: URL) { delegate.model.recent = [url] }
    public func seedAccessibilityFixture(_ directory: URL) throws {
        let file = directory.appending(path: "Screenshot 2026-12-15 at 01.00.00.png")
        if !FileManager.default.fileExists(atPath: file.path) {
            try FileManager.default.copyItem(at: directory.appending(path: "edit.png"), to: file)
        }
        seedRecentCapture(file)
        delegate.model.unfinished = [directory.appending(path: "SnapShadows-test.partial.mov")]
    }
#endif
    public func savedCapture(_ requested: URL?) -> URL? { delegate.model.handoff(requested) }
    public func show() { delegate.showCapturePanel() }
    public func settings() { delegate.openSettings(.general) }
    public func hideSettings() { delegate.hideSettings() }
    public func refresh(_ note: Notification) { delegate.applicationDidBecomeActive(note) }
    public func screens(_ note: Notification) { delegate.applicationDidChangeScreenParameters(note) }
    public func finish(_ note: Notification) { delegate.applicationWillTerminate(note) }
}
