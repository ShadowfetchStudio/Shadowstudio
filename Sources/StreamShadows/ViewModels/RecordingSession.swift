import StudioKit
import Foundation
import AppKit
import UniformTypeIdentifiers

@MainActor
final class RecordingSession {
    fileprivate var recordingTimer: Timer?
    fileprivate var readingRecordingFileSize = false
    fileprivate var recordingAccumulatedSeconds: TimeInterval = 0
    fileprivate var recordingSegmentStartDate: Date?
    fileprivate var countdownTask: Task<Void, Never>?
    fileprivate var warnedAboutSpace = false
    fileprivate var stoppedForSpace = false

    // Partial filenames contain an app-generated UUID, even across folder aliases.
    var replaySaveCancellation: CommandCancellation?
    var recoveringPartialID: String?
    var trashingPartialIDs: Set<String> = []
}

extension StreamViewModel {
    func prepareRecordingShutdown() {
        take.countdownTask?.cancel()
        take.recordingTimer?.invalidate()
        take.recordingTimer = nil
    }

    // MARK: - Recording Control (On-Click Save Panel + Countdown + Pause/Resume)

    public func toggleRecording() {
        if recordingState.isActive {
            stopRecording()
        } else {
            startRecording()
        }
    }

    public func startRecording() {
        guard !shuttingDown, !recordingState.isActive else { return }

        guard detectedFFmpegPath != nil else {
            failRecording(LocalRecorderError.ffmpegNotFound.localizedDescription)
            return
        }

        if let issue = captureSetupIssue {
            failRecording(issue)
            return
        }

        let destination: RecordingDestination
        if askRecordingLocationOnRecord {
            guard let picked = promptForRecordingSaveLocation() else {
                // User cancelled Save dialog
                return
            }
            do {
                destination = try RecordingDestination.selected(picked, format: recordingFormat)
            } catch {
                failRecording(error.localizedDescription)
                return
            }
            recordingDirectoryPath = picked.deletingLastPathComponent().path
        } else {
            let folderURL = URL(fileURLWithPath: recordingDirectoryPath, isDirectory: true)
            destination = .automatic(in: folderURL, format: recordingFormat)
        }

        alerts.prepare()
        if recordingCountdownEnabled {
            beginRecordingCountdown(to: destination)
        } else {
            beginRecordingImmediately(to: destination)
        }
    }

    private func promptForRecordingSaveLocation() -> URL? {
        let defaultDir = URL(fileURLWithPath: recordingDirectoryPath, isDirectory: true)
        try? FileManager.default.createDirectory(at: defaultDir, withIntermediateDirectories: true)
        let suggested = LocalRecorder.makeRecordingURL(in: defaultDir, format: recordingFormat)
        let panel = StudioPanel.save(suggested.lastPathComponent,
            types: UTType(filenameExtension: recordingFormat.fileExtension).map { [$0] } ?? [],
            title: "Save Recording As", prompt: "Start Recording", creating: true)
        panel.directoryURL = defaultDir
        NSApp.activate(ignoringOtherApps: true)
        return panel.runModal() == .OK ? panel.url : nil
    }

    private func beginRecordingCountdown(to destination: RecordingDestination) {
        take.countdownTask?.cancel()
        recordingState = .countdown(remaining: 3, fileURL: destination.url)
        take.countdownTask = Task { [weak self] in
            for remaining in stride(from: 3, through: 1, by: -1) {
                guard !Task.isCancelled, let self else { return }
                self.recordingState = .countdown(remaining: remaining, fileURL: destination.url)
                try? await Task.sleep(for: .seconds(1))
            }
            guard !Task.isCancelled, let self else { return }
            self.beginRecordingImmediately(to: destination)
        }
    }

    func beginRecordingImmediately(to destination: RecordingDestination) {
        if let issue = captureSetupIssue {
            failRecording(issue)
            return
        }
        recordingElapsedText = "00:00:00"
        take.warnedAboutSpace = false
        take.stoppedForSpace = false
        recordingCapacity = ""
        recordingFileSizeText = "0 MB"
        take.recordingAccumulatedSeconds = 0

        do {
            let savedURL = try recorder.start(
                destination: destination,
                format: recordingFormat,
                preset: qualityPreset,
                encoder: recordingEncoder,
                customFFmpegPath: customFFmpegPath,
                highQuality: highQualityRecording, separateAudio: separateAudio
            )
            let now = Date()
            take.recordingSegmentStartDate = now
            recordingState = .recording(startedAt: now, fileURL: savedURL)
            startRecordingTimer()
            updateSleepAssertion()
            updateCompositorConfig()
            pushAudioMixerSettings()
        } catch {
            failRecording(error.localizedDescription)
            updateSleepAssertion()
            updateCompositorConfig()
            pushAudioMixerSettings()
            appendLog("Recording failed to start: \(error.localizedDescription)")
        }
    }

    public func togglePauseRecording() {
        switch recordingState {
        case .recording(let startedAt, let fileURL):
            take.recordingAccumulatedSeconds += max(0, Date().timeIntervalSince(startedAt))
            take.recordingSegmentStartDate = nil
            recorder.setPaused(true)
            recordingState = .paused(accumulated: take.recordingAccumulatedSeconds, fileURL: fileURL)
            refreshOutputState()
            appendLog("Recording paused.")
        case .paused(_, let fileURL):
            let resumedAt = Date()
            take.recordingSegmentStartDate = resumedAt
            recorder.setPaused(false)
            recordingState = .recording(startedAt: resumedAt, fileURL: fileURL)
            refreshOutputState()
            appendLog("Recording resumed.")
        default:
            break
        }
    }

    public func stopRecording() {
        guard recordingState.isActive, recordingState != .stopping else { return }
        if recordingState.isCountdown {
            take.countdownTask?.cancel()
            take.countdownTask = nil
            recordingState = .idle
            return
        }

        recordingState = .stopping
        take.recordingTimer?.invalidate()
        take.recordingTimer = nil
        take.recordingSegmentStartDate = nil
        updateSleepAssertion()
        updateCompositorConfig()
        pushAudioMixerSettings()
        recorder.stop()
        appendLog("Finalizing recording…")
    }

    public func chooseRecordingFolder() {
        let panel = StudioPanel.folder("Choose Default Recordings Folder", prompt: "Choose Folder", creating: true,
            directory: URL(fileURLWithPath: recordingDirectoryPath, isDirectory: true))
        NSApp.activate(ignoringOtherApps: true)
        if panel.runModal() == .OK, let url = panel.url {
            recordingDirectoryPath = url.path
        }
    }

    public func openRecordingsFolder() {
        let url = URL(fileURLWithPath: recordingDirectoryPath, isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        NSWorkspace.shared.open(url)
    }

    public func revealLastRecordingInFinder() {
        guard let url = lastRecordingURL else { return }
        guard FileManager.default.fileExists(atPath: url.path) else {
            lastRecordingURL = nil
            statusBanner = "The last recording could not be found at \(url.lastPathComponent). It may have been moved or deleted."
            return
        }
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    private func startRecordingTimer() {
        take.recordingTimer?.invalidate()
        take.recordingTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                let segment = self.take.recordingSegmentStartDate.map { max(0, Date().timeIntervalSince($0)) } ?? 0
                let total = Int(self.take.recordingAccumulatedSeconds + segment)
                self.recordingElapsedText = Self.formatDuration(total)

                // A removable or network recording volume can stall a metadata read.
                // Leave the UI responsive and allow at most one outstanding query.
                guard !self.take.readingRecordingFileSize, let url = self.recorder.inProgressURL else { return }
                self.take.readingRecordingFileSize = true
                let (size, free) = await Task.detached(priority: .utility) {
                    (try? LocalRecorder.recordingFileSize(at: url),
                     LocalRecorder.availableDiskSpaceBytes(for: url.deletingLastPathComponent()))
                }.value
                self.take.readingRecordingFileSize = false
                guard self.recorder.inProgressURL == url,
                      self.recordingState.isRecording || self.recordingState.isPaused else { return }
                if let size { self.recordingFileSizeText = LocalRecorder.formatByteCount(size) }
                guard let free else { self.recordingCapacity = "Capacity unavailable"; return }
                let kbps = self.qualityPreset.recordingVideoBitrateKbps(highQuality: self.highQualityRecording) + 320
                let estimate = StorageEstimate(free: free, written: size ?? 0, elapsed: total,
                                               nominalKbps: kbps, warningGB: self.lowStorageGB)
                self.recordingCapacity = "\(LocalRecorder.formatByteCount(free)) free · ~\(Self.formatDuration(estimate.remainingSeconds)) left"
                if estimate.level == .stop {
                    self.take.stoppedForSpace = true
                    self.stopRecording()
                    self.statusBanner = Self.spaceStopNotice
                    self.alerts.post(.recordingStopped("Shadow Studio stopped the recording to keep enough space to save it. Check the recording volume."),
                                     sound: self.alertSoundEnabled)
                } else if estimate.level == .warning && !self.take.warnedAboutSpace {
                    self.take.warnedAboutSpace = true
                    self.statusBanner = "Low recording space. \(self.recordingCapacity)"
                } else if estimate.level == .normal {
                    self.take.warnedAboutSpace = false
                }
            }
        }
    }

    func wireRecorder() {
        recorder.onLogLine = { [weak self] line in
            Task { @MainActor in
                self?.appendLog(line)
            }
        }
        recorder.onFinished = { [weak self] savedURL, code, errorMessage in
            Task { @MainActor in
                guard let self else { return }
                self.take.recordingTimer?.invalidate()
                self.take.recordingTimer = nil
                self.recordingFileSizeText = ""
                self.recordingCapacity = ""
                if self.schedule?.running == true { self.cancelSchedule() }

                if errorMessage == LocalRecorder.nothingRecordedMessage, self.recordingState == .stopping {
                    // Stop came before the first frame. There is nothing to save, and nothing went wrong.
                    self.recordingState = .idle
                    self.statusBanner = "Nothing was recorded. Recording stopped before its first frame."
                    self.appendLog(LocalRecorder.nothingRecordedMessage)
                    self.updateSleepAssertion()
                    self.updateCompositorConfig()
                    self.pushAudioMixerSettings()
                    return
                }
                var takeWarning: String?
                if let errorMessage {
                    self.recordingState = .error(errorMessage)
                    self.appendLog(errorMessage)
                } else {
                    self.recordingState = .idle
                    if let savedURL {
                        self.lastRecordingURL = savedURL
                        self.appendLog("Recording saved: \(savedURL.path)")
                        // The file keeps a constant frame rate by repeating pictures, so
                        // a decoded check passes even when the encoder fell behind.
                        if let warning = Self.savedTakeWarning(self.recorder.droppedVideoFrames,
                                                              fps: self.qualityPreset.fps,
                                                              stoppedForSpace: self.take.stoppedForSpace,
                                                              lostAudioBlocks: self.recorder.droppedAudioBlocks) {
                            takeWarning = warning
                            self.appendLog(warning)
                        }
                    } else {
                        self.appendLog("Recording stopped (exit \(code)).")
                    }
                }
                self.alertForRecordingEnd(error: errorMessage)
                // Last, so "Recording saved." does not talk over it.
                if let takeWarning { self.statusBanner = takeWarning }
                self.updateSleepAssertion()
                self.updateCompositorConfig()
                self.pushAudioMixerSettings()
            }
        }
    }

    static let spaceStopNotice = "Recording stopped to reserve space for saving the file. Check the recording volume."

    /// Finalization can report lost frames after the reserve guard stops a
    /// take. Keep the reason for stopping visible alongside the quality issue.
    static func savedTakeWarning(_ frames: Int, fps: Int, stoppedForSpace: Bool, lostAudioBlocks: Int = 0) -> String? {
        if lostAudioBlocks > 0 {
            let prefix = stoppedForSpace ? "Recording stopped to reserve space. " : ""
            let unit = frames == 1 ? "frame" : "frames"
            let damage = frames > 0 ? "missing audio and \(frames) skipped \(unit)" : "missing audio"
            return "\(prefix)Check the recording for \(damage) before sharing."
        }
        let skipped = skippedFramesWarning(frames, fps: fps)
        guard stoppedForSpace else { return skipped }
        guard skipped != nil else { return spaceStopNotice }
        return "Recording stopped to reserve space. Check the recording volume and review the take for \(frames) skipped frames."
    }

    /// Warn once a saved take lost at least a second of pictures.
    static func skippedFramesWarning(_ frames: Int, fps: Int) -> String? {
        guard frames >= max(1, fps) else { return nil }
        return "The recording skipped \(frames) frames while the Mac was busy. Review it before sharing."
    }
}
