import StudioKit
import AppKit
import AVFoundation
import Foundation
import Speech
import UniformTypeIdentifiers

/// A follow-up the banner offers next to its message.
enum BannerAction: Equatable {
    case retryGeneration
    case openEngineSetup
    case showInFinder(URL)
    case openPrivacy(PrivacyPane)
}

enum PrivacyPane: String {
    case microphone = "Privacy_Microphone"
    case speechRecognition = "Privacy_SpeechRecognition"

    var url: URL {
        URL(string: "x-apple.systempreferences:com.apple.preference.security?\(rawValue)")!
    }
}

/// The engine as the user sees it. Generation uses a warm worker that keeps the model loaded
/// between renders, or a fresh process per render when the person turns that off.
enum EngineState: Equatable {
    case checking
    case ready(String)
    case needsSetup(String)
    case busy(String)
    case failed(String)

    var title: String {
        switch self {
        case .checking: "Checking engine…"
        case .ready: "Engine ready"
        case .needsSetup: "Set up voice engine"
        case .busy: "Generating…"
        case .failed: "Last generation failed"
        }
    }

    var detail: String {
        switch self {
        case .checking: "Looking for the local voice engine."
        case .ready(let text), .needsSetup(let text), .busy(let text), .failed(let text): text
        }
    }

    var symbol: String {
        switch self {
        case .checking: "hourglass"
        case .ready: "checkmark.circle.fill"
        case .needsSetup: "wrench.and.screwdriver"
        case .busy: "waveform"
        case .failed: "exclamationmark.triangle.fill"
        }
    }
}

@MainActor
final class WorkspaceStore: ObservableObject {
    @Published var references: [VoiceReference] = []
    @Published var generatedClips: [GeneratedClip] = []
    @Published private(set) var unavailableClipIDs: Set<UUID> = []
    private var unavailableReferences: [VoiceReference] = []
    @Published var selectedReferenceId: UUID?
    @Published private(set) var libraryIssue: String?
    @Published private(set) var libraryReady = false
    /// When the previous index was saved. Set only if the current one can't be read and that one can.
    @Published private(set) var previousLibraryDate: Date?
    /// Original files already recovered, so removing a recovered voice doesn't bring it back.
    private var recoveredTakes: [String] = []
    /// The last valid index read or written here, to recognize the file on disk without decoding it.
    private var savedIndex: Data?
    private var openingLibrary = false
    @Published var engineReady = false
    @Published private(set) var engineChecked = false
    @Published var engineStatusMessage = "Checking the local voice engine…"
    @Published private(set) var engineInspection: EngineInspection?
    /// The last generation failure, cleared by the next successful start.
    @Published private(set) var lastGenerationFailure: String?
    @Published var isGenerating = false
    @Published var generationProgress: Double = 0
    @Published var generationMessage = ""
    @Published private(set) var generationStartedAt: Date?
    @Published var isTranscribing = false
    @Published private(set) var importsInProgress = 0
    private var pendingWrites = 0
    var pendingFileWork: Bool { importsInProgress > 0 || pendingWrites > 0 }

    // Reserve before scheduling, including the gap before the task first runs.
    private func scheduleWrite(_ operation: @escaping @MainActor () async -> Void) {
        pendingWrites += 1
        Task {
            defer { pendingWrites -= 1 }
            await operation()
        }
    }
    @Published var statusBanner: String? { didSet { bannerAction = nil } }
    @Published var errorBanner: String? { didSet { bannerAction = nil } }
    @Published var bannerAction: BannerAction?
    /// Speaks how a take, import, transcription, generation or export ended. Never its progress.
    var announce: (String) -> Void = { StudioAnnouncer().announce($0) }
    /// For a request that can't start or finish now: on screen and spoken.
    func reportProblem(_ message: String) {
        errorBanner = message
        announce(message)
    }
    private func announceFailure() { if let errorBanner { announce(errorBanner) } }
    /// A job whose result couldn't be saved didn't succeed.
    private func announceSuccess() { if let message = saveFailure ?? statusBanner { announce(message) } }

    /// What opening the library brought up, waiting for the room to be on screen.
    @Published private(set) var openingNews: String?
    /// Collected while the library opens, so one announcement doesn't cut off another.
    private var gatheredNews: [String]?

    func speakOpeningNews() {
        guard let news = openingNews else { return }
        openingNews = nil
        announce(news)
    }
    private func tellOnOpening(_ news: String) {
        if gatheredNews != nil { gatheredNews?.append(news) }
        else { openingNews = [openingNews, news].compactMap { $0 }.joined(separator: " ") }
    }
    /// Adds news without hiding what the banner already says.
    func reportOnOpening(_ message: String, spoken: String? = nil) {
        let action = bannerAction
        // Spoken by the room, through speakOpeningNews.
        statusBanner = [statusBanner, message].compactMap { $0 }.joined(separator: " ")
        bannerAction = action
        tellOnOpening(spoken ?? message)
    }

    @Published private(set) var locations: StudioLocations {
        didSet {
            // Another engine folder means another model. Free the old one.
            if locations.runtimeDir != oldValue.runtimeDir || locations.engineScript != oldValue.engineScript {
                engineWorker.releaseWhenIdle()
            }
        }
    }
    var projectRoot: URL { locations.home }
    var dataRoot: URL { locations.dataRoot }
    var referencesDir: URL { dataRoot.appendingPathComponent("references", isDirectory: true) }
    var outputsDir: URL { dataRoot.appendingPathComponent("outputs", isDirectory: true) }
    var runtimeDir: URL { locations.runtimeDir }
    var engineScriptURL: URL { locations.engineScript }
    var setupScriptURL: URL { locations.setupScript }
    private var libraryFileURL: URL { dataRoot.appendingPathComponent("library.json") }
    private let requireEngineSource: Bool
    private let temporaryDirectory: URL
    private let defaults: UserDefaults

    private var managesTemporaryFiles = false
    private var activeProcess: Process?
    @Published private(set) var cancellationRequested = false
    @Published private(set) var lastProgressAt: Date?
    private var cancellationDeadline: Task<Void, Never>?
    private var lastRequest: (script: String, settings: SynthesisSettings, voice: VoiceReference)?
    private static let unsavedTake = "The audio is on disk, but the library couldn’t be saved. Export this take before closing Shadow Studio."
    private var pendingEdit: Task<Void, Never>?
    private var transcriptionTask: Task<Void, Never>?
    var transcriber: @Sendable (URL) async throws -> String = { try await OnDeviceTranscriber.transcribe(url: $0) }
    /// Whether on-device recognition may start without asking. A new import is transcribed at
    /// once only then: importing never raises the permission prompt by itself.
    var transcribesWithoutAsking: () -> Bool = { SFSpeechRecognizer.authorizationStatus() == .authorized }
    @Published private(set) var saveFailure: String?
    /// Another copy of the app saved this library since it was read here. Nothing is written until the person chooses.
    @Published private(set) var libraryChangedElsewhere = false

    static let keepEngineLoadedDefaultsKey = "keepEngineLoaded"
    /// Keep the voice model in a warm worker between renders. Off starts a process per render.
    @Published var keepsEngineLoaded: Bool {
        didSet { if !keepsEngineLoaded { engineWorker.releaseWhenIdle() } }
    }
    /// True while a warm worker holds the model in memory.
    @Published private(set) var engineLoaded = false
    let engineWorker = EngineWorker()
    private var renderingWarm = false

    convenience init() {
        let locations = StudioLocations.resolve()
        // Only a checkout needs its project folder. The standard layout creates its own folder.
        self.init(locations: locations, requireEngineSource: locations.isCheckout)
        managesTemporaryFiles = true
    }

    convenience init(root: URL, requireEngineSource: Bool = false) {
        self.init(locations: .checkout(root), requireEngineSource: requireEngineSource)
    }

    init(locations: StudioLocations, requireEngineSource: Bool = false, defaults: UserDefaults = StudioCopy.settings,
         temporaryDirectory: URL = FileManager.default.temporaryDirectory) {
        self.locations = locations
        self.temporaryDirectory = temporaryDirectory
        self.requireEngineSource = requireEngineSource
        self.defaults = defaults
        keepsEngineLoaded = defaults.object(forKey: Self.keepEngineLoadedDefaultsKey) as? Bool ?? true
        engineWorker.onLoadedChange = { [weak self] loaded in self?.engineLoaded = loaded }
    }

    private enum LibraryError: Error { case missingProject, missingIndex, invalidMetadata, invalidStorage, newerVersion, changedElsewhere }

    var engineState: EngineState {
        if isGenerating { return .busy(generationMessage) }
        if !engineChecked { return .checking }
        if !engineReady { return .needsSetup(engineStatusMessage) }
        if let lastGenerationFailure { return .failed(lastGenerationFailure) }
        return .ready(engineLoaded ? engineStatusMessage + " · Loaded for quick renders" : engineStatusMessage)
    }

    func openLibrary() async {
        guard !openingLibrary && !libraryReady else { return }
        openingLibrary = true
        gatheredNews = gatheredNews ?? []
        await loadLibrary()
        openingLibrary = false
        // The library is already usable here.
        if libraryReady { await recoverTakes() }
        let news = (gatheredNews ?? []) + [libraryIssue].compactMap { $0 }
        gatheredNews = nil
        if !news.isEmpty { tellOnOpening(news.joined(separator: " ")) }
    }

    private func loadLibrary() async {
        libraryIssue = nil
        previousLibraryDate = nil
        savedIndex = nil
        do {
            let data = dataRoot, script = engineScriptURL, require = requireEngineSource
            let opened = try await Task.detached(priority: .userInitiated) {
                try Self.readLibrary(dataRoot: data, engineScript: script, requireEngineSource: require)
            }.value
            references = opened.library.references
            generatedClips = opened.library.generatedClips
            unavailableReferences = opened.unavailableReferences
            unavailableClipIDs = opened.unavailableClipIDs
            savedIndex = opened.index
            recoveredTakes = opened.library.recoveredTakes ?? []
            if !unavailableReferences.isEmpty {
                reportOnOpening("Some voice files are unavailable. Return them to VoiceData/references and reopen Shadow Studio. Your transcripts are saved.")
            }
            selectedReferenceId = references.first { $0.id == opened.library.selectedReferenceId }?.id ?? references.first?.id
            libraryReady = true
            // Explicitly injected stores must never perform maintenance on shared temporary files.
            if managesTemporaryFiles {
                let temporary = temporaryDirectory, outputs = outputsDir, inputs = referencesDir
                Task.detached(priority: .background) {
                    _ = Self.removeStaleTemporaryFiles(temporary: temporary, outputs: outputs, references: inputs)
                }
            }
            await refreshEngineStatus()
        } catch LibraryError.missingProject {
            libraryIssue = "Shadow Studio can’t find the Voice project folder. Reconnect the drive or restore the folder, then try again."
        } catch LibraryError.invalidMetadata {
            libraryIssue = "VoiceData/library.json contains invalid audio names, timing or duplicate IDs. Restore a valid copy and try again. No library data was changed."
            await offerPreviousLibrary()
        } catch LibraryError.missingIndex {
            libraryIssue = "VoiceData/library.json is missing. Return the file and try again."
            await offerPreviousLibrary()
        } catch LibraryError.newerVersion {
            libraryIssue = Self.newerLibrary + " Update Shadow Studio to open it. Nothing was changed."
        } catch LibraryError.invalidStorage {
            libraryIssue = "Check that VoiceData contains a regular library.json file and real references and outputs folders. Replace any links there with the original files or folders, then try again."
        } catch {
            libraryIssue = "Your library could not be opened. Check VoiceData/library.json and folder access. " + error.localizedDescription
            if error is DecodingError { await offerPreviousLibrary() }
        }
    }

    /// Lists recordings that were cut off by a crash or force quit, each as a repaired copy.
    private func recoverTakes() async {
        let folder = referencesDir
        let listed = Set((references + unavailableReferences).map(\.audioFilename) + recoveredTakes)
        let found = await Task.detached(priority: .utility) {
            await TakeRecovery.recover(in: folder, listed: listed)
        }.value
        // If another copy of the app saved meanwhile, leave its index alone. The next launch retries.
        guard !found.isEmpty, libraryReady, folder == referencesDir,
              (try? Data(contentsOf: libraryFileURL)) == savedIndex else { return }
        for take in found.sorted(by: { $0.recordedAt < $1.recordedAt }) {
            let analysis = take.analysis
            references.insert(VoiceReference(
                id: UUID(),
                name: "Recovered Take, \(take.recordedAt.formatted(date: .abbreviated, time: .shortened))",
                audioFilename: take.filename, transcript: take.passage?.text ?? "", source: .recorded,
                duration: analysis.duration, sampleRate: analysis.sampleRate, channels: analysis.channels,
                peakDb: analysis.peakDb, rmsDb: analysis.rmsDb, clipped: analysis.clipped,
                trimStart: 0, trimEnd: 0, scriptTitle: take.passage?.title, originalFormat: "WAV", createdAt: take.recordedAt,
                // The reading may have stopped partway, so ask for a check of the words.
                transcriptSelection: take.passage.map { _ in .init(start: 0, end: 0) }
            ), at: 0)
            recoveredTakes.append(take.original)
        }
        if selectedReferenceId == nil { selectedReferenceId = references.first?.id }
        saveLibrary(announcing: false)
        let message = found.count == 1
            ? "Recovered a take that wasn’t saved. Play it in Voice Editor and check its transcript. The original file is kept."
            : "Recovered \(found.count) takes that weren’t saved. Play them in Voice Editor and check their transcripts. The original files are kept."
        reportOnOpening(message, spoken: saveFailure)
    }

    private static let newerLibrary = "This library was saved by a newer version of Shadow Studio."

    private func offerPreviousLibrary() async {
        let data = dataRoot
        previousLibraryDate = await Task.detached(priority: .userInitiated) { () -> Date? in
            guard (try? Self.previousIndex(in: data)) != nil else { return nil }
            let attributes = try? FileManager.default.attributesOfItem(atPath: Self.previousIndexURL(in: data).path)
            return attributes?[.modificationDate] as? Date
        }.value
    }

    /// Replaces an unreadable index with the one before it, after the person asks for that.
    /// The unreadable file is kept beside it.
    func openPreviousLibrary() async {
        guard !openingLibrary, !libraryReady, previousLibraryDate != nil else { return }
        let data = dataRoot
        let result = await Task.detached(priority: .userInitiated) {
            Result { try Self.restorePreviousIndex(in: data) }
        }.value
        switch result {
        case .success(let kept):
            await openLibrary()
            guard libraryReady, let kept else { return }
            reportOnOpening("Opened the previous version of your library. The unreadable file was kept as “\(kept)”.")
        case .failure(let error):
            let issue = "The previous version could not be opened. Nothing was removed. " + error.localizedDescription
            libraryIssue = issue
            tellOnOpening(issue)
        }
    }

    /// Switches from a missing checkout to the per-user library. Never moves or copies files.
    func useStandardLibrary() async {
        guard flushPendingEdits() else { return }
        defaults.set(true, forKey: StudioLocations.standardLibraryDefaultsKey)
        locations = StudioLocations.resolve(chosenRuntime: defaults.string(forKey: StudioLocations.runtimeDefaultsKey),
                                            preferStandard: true)
        libraryReady = false
        await openLibrary()
    }

    /// Uses an existing runtime folder, for example one created by setup.sh elsewhere.
    @discardableResult
    func useRuntimeFolder(_ folder: URL?) async -> EngineInspection {
        if let folder {
            defaults.set(folder.standardizedFileURL.path, forKey: StudioLocations.runtimeDefaultsKey)
        } else {
            defaults.removeObject(forKey: StudioLocations.runtimeDefaultsKey)
        }
        locations = locations.withRuntime(folder)
        return await refreshEngineStatus()
    }

    func presentRuntimeFolderPanel() {
        let panel = StudioPanel.folder("Choose Voice Engine Folder", prompt: "Use Folder", creating: true,
            directory: runtimeDir.deletingLastPathComponent(),
            message: "Choose a folder created by voice engine setup. It contains venv, model and ready.json.")
        guard panel.runModal() == .OK, let folder = panel.url else { return }
        Task {
            let result = await useRuntimeFolder(folder)
            if result.ready {
                let message = "Using the voice engine in “\(folder.lastPathComponent)”."
                statusBanner = message
                announce(message)
            } else {
                reportProblem(result.summary)
                bannerAction = .openEngineSetup
            }
        }
    }

    nonisolated static func resolveProjectRoot(
        override: String? = ProcessInfo.processInfo.environment["VOICESHADOWS_ROOT"],
        bundle: URL = Bundle.main.bundleURL,
        buildRoot: String? = Bundle.main.object(forInfoDictionaryKey: "VoiceShadowsProjectRoot") as? String,
        workingDirectory: URL = URL(fileURLWithPath: FileManager.default.currentDirectoryPath, isDirectory: true)
    ) -> URL {
        if let override, !override.isEmpty { return URL(fileURLWithPath: override, isDirectory: true) }
        guard bundle.pathExtension == "app" else { return workingDirectory }
        let folder = bundle.deletingLastPathComponent()
        let checkout = folder.deletingLastPathComponent()
        if folder.lastPathComponent == "dist",
           FileManager.default.fileExists(atPath: checkout.appendingPathComponent("runtime/engine.py").path) {
            return checkout
        }
        // A local copy in Applications still belongs to its signed build's checkout.
        // Never run an arbitrary engine from the app's launch directory.
        if let buildRoot, buildRoot.hasPrefix("/") {
            return URL(fileURLWithPath: buildRoot, isDirectory: true)
        }
        return bundle.appendingPathComponent("Contents/Resources", isDirectory: true)
    }

    var selectedReference: VoiceReference? {
        get { references.first(where: { $0.id == selectedReferenceId }) }
        set {
            guard var updated = newValue, let idx = references.firstIndex(where: { $0.id == updated.id }) else { return }
            let previous = references[idx]
            guard previous != updated else { return }
            updated.trackTranscript(from: previous)
            references[idx] = updated
            if updated.selection == previous.selection &&
                (updated.name != previous.name || updated.transcript != previous.transcript) {
                scheduleTextSave()
            } else {
                saveLibrary()
            }
        }
    }

    func audioURL(for reference: VoiceReference) -> URL {
        referencesDir.appendingPathComponent(reference.audioFilename)
    }

    func audioURL(for clip: GeneratedClip) -> URL {
        outputsDir.appendingPathComponent(clip.audioFilename)
    }

    func checkEngineStatus() {
        Task { await refreshEngineStatus() }
    }

    /// Inspects the runtime folder off the main actor. Starts no process.
    @discardableResult
    func refreshEngineStatus() async -> EngineInspection {
        let runtime = runtimeDir, script = engineScriptURL
        let inspection = await Task.detached(priority: .utility) {
            EngineInspection.inspect(runtimeDir: runtime, engineScript: script)
        }.value
        guard runtime == runtimeDir else { return inspection }
        // Setup can link another precision into the same folder.
        if engineInspection != nil && engineInspection != inspection { engineWorker.releaseWhenIdle() }
        engineInspection = inspection
        engineReady = inspection.ready
        engineStatusMessage = inspection.summary
        engineChecked = true
        return inspection
    }

    func makeNewRecordingURL() -> URL {
        let filename = "take-\(UUID().uuidString.lowercased()).wav"
        return referencesDir.appendingPathComponent(filename)
    }

    /// Analyzes a finished take off the main actor, then adds it to the library.
    func scheduleRecordedTake(url: URL, script: CalibrationScript) {
        scheduleWrite { await self.registerRecordedTake(url: url, script: script) }
    }

    private func registerRecordedTake(url: URL, script: CalibrationScript) async {
        let analysis = await Task.detached(priority: .userInitiated) {
            Result { try Self.analyzeWAV(at: url) }
        }.value
        addRecordedTake(url: url, script: script, analysis: analysis)
    }

    /// Used only while the app is quitting, when there is no later turn of the run loop.
    func registerRecordedTakeNow(url: URL, script: CalibrationScript) {
        addRecordedTake(url: url, script: script, analysis: Result { try Self.analyzeWAV(at: url) })
    }

    private func addRecordedTake(url: URL, script: CalibrationScript, analysis result: Result<AudioAnalysis, Error>) {
        errorBanner = nil
        do {
            let analysis = try result.get()
            let count = references.filter { $0.source == .recorded }.count + 1
            let ref = VoiceReference(
                id: UUID(),
                name: "\(script.title) — Take \(count)",
                audioFilename: url.lastPathComponent,
                transcript: script.text,
                source: .recorded,
                duration: analysis.duration,
                sampleRate: analysis.sampleRate,
                channels: analysis.channels,
                peakDb: analysis.peakDb,
                rmsDb: analysis.rmsDb,
                clipped: analysis.clipped,
                trimStart: 0,
                trimEnd: 0,
                scriptTitle: script.title,
                originalFormat: "WAV",
                createdAt: Date()
            )
            references.insert(ref, at: 0)
            selectedReferenceId = ref.id
            if saveLibrary(announcing: false) { TakePassage.remove(from: url) }
            if analysis.peakDb < -54 {
                errorBanner = "The take was saved but is too quiet to use. Check the microphone connection, mute and input level."
                statusBanner = nil
                announce(saveFailure ?? errorBanner ?? "")
                return
            }
            statusBanner = "Saved take (\(String(format: "%.1f", analysis.duration)) s, peak \(String(format: "%.1f", analysis.peakDb)) dBFS)."
            announceSuccess()
        } catch {
            errorBanner = "The take was recorded but could not be read. \(error.localizedDescription)"
            bannerAction = .showInFinder(url)
            announceFailure()
        }
    }

    static let importableExtensions: Set<String> = ["wav", "mp3", "m4a", "aif", "aiff", "flac"]

    func presentImportWAVPanel() {
        let panel = StudioPanel.files([.wav, .mp3, .aiff, .mpeg4Audio, .audio], title: "Import Voice Audio",
            prompt: "Import", multiple: true,
            message: "Choose clean recordings of one speaker. 12–25 seconds is ideal. Longer files get a suggested segment you can adjust.")
        if panel.runModal() == .OK {
            importAudioFiles(panel.urls)
        }
    }

    /// Imports files one after another without blocking the window.
    func importAudioFiles(_ urls: [URL], skipped: [URL] = []) {
        guard !urls.isEmpty else { return }
        importsInProgress += 1
        Task {
            defer { importsInProgress -= 1 }
            var failed = skipped
            let total = urls.count + skipped.count
            for (index, url) in urls.enumerated() {
                let progress = total > 1 ? " (\(index + 1) of \(urls.count))" : ""
                if await importOne(from: url, progress: progress) == nil { failed.append(url) }
            }
            guard total > 1 else {
                // One new voice: start on the words while the person checks the trim, the way
                // they would next choose Transcribe on Mac. Several voices wait for review.
                if failed.isEmpty, let ref = selectedReference, ref.transcript.isEmpty, ref.isDurationValid,
                   transcribesWithoutAsking() {
                    let imported = statusBanner
                    autoTranscribeSelected()
                    if isTranscribing, let imported { statusBanner = imported + " Transcribing it on this Mac…" }
                }
                if failed.isEmpty { announceSuccess() } else { announceFailure() }
                return
            }
            let count = total - failed.count
            if failed.isEmpty {
                statusBanner = "Imported \(count) voices. Review each transcript in Voice Editor."
                announceSuccess()
            } else {
                let names = failed.prefix(3).map(\.lastPathComponent).joined(separator: ", ")
                let rest = failed.count > 3 ? " and \(failed.count - 3) more" : ""
                statusBanner = nil
                errorBanner = "Imported \(count) of \(total). Check the format and access for \(names)\(rest)."
                announce(saveFailure ?? errorBanner ?? "")
            }
        }
    }

    /// Copies or converts, analyzes and adds one file. All file work runs off the main actor.
    /// A failure removes the partial copy so nothing unlisted stays in VoiceData.
    @discardableResult
    func importAudioFile(from sourceURL: URL, progress: String = "") async -> VoiceReference? {
        importsInProgress += 1
        defer { importsInProgress -= 1 }
        return await importOne(from: sourceURL, progress: progress)
    }

    private func importOne(from sourceURL: URL, progress: String) async -> VoiceReference? {
        errorBanner = nil
        let baseName = sourceURL.deletingPathExtension().lastPathComponent
        let ext = sourceURL.pathExtension.lowercased()
        let formatLabel = ext.isEmpty ? "AUDIO" : ext.uppercased()
        let destFilename = "import-\(UUID().uuidString.lowercased()).wav"
        let destURL = referencesDir.appendingPathComponent(destFilename)
        statusBanner = "Importing\(progress) “\(baseName)”…"

        let prepared = await Task.detached(priority: .userInitiated) {
            Result { try Self.prepareImport(from: sourceURL, to: destURL) }
        }.value
        do {
            let (analysis, defaultStart, defaultEnd) = try prepared.get()
            let ref = VoiceReference(
                id: UUID(),
                name: baseName,
                audioFilename: destFilename,
                transcript: "",
                source: .imported,
                duration: analysis.duration,
                sampleRate: analysis.sampleRate,
                channels: analysis.channels,
                peakDb: analysis.peakDb,
                rmsDb: analysis.rmsDb,
                clipped: analysis.clipped,
                trimStart: defaultStart,
                trimEnd: defaultEnd,
                scriptTitle: nil,
                originalFormat: formatLabel,
                createdAt: Date()
            )
            references.insert(ref, at: 0)
            selectedReferenceId = ref.id
            saveLibrary(announcing: false)
            let windowNote = defaultEnd > 0
                ? " Suggested segment \(String(format: "%.1f", defaultStart))–\(String(format: "%.1f", defaultEnd)) s."
                : ""
            // Spoken by importAudioFiles, once for all files.
            statusBanner = "Imported “\(baseName)” (\(String(format: "%.1f", analysis.duration)) s).\(windowNote)"
            return ref
        } catch {
            statusBanner = nil
            // Spoken by importAudioFiles, once for all files.
            errorBanner = "Couldn’t import “\(sourceURL.lastPathComponent)”. It may be damaged or in an unsupported format. Try exporting it again as WAV. (\(error.localizedDescription))"
            return nil
        }
    }

    nonisolated static func prepareImport(from sourceURL: URL, to destURL: URL) throws
        -> (analysis: AudioAnalysis, start: Double, end: Double) {
        let didAccess = sourceURL.startAccessingSecurityScopedResource()
        defer { if didAccess { sourceURL.stopAccessingSecurityScopedResource() } }
        let fm = FileManager.default
        let input = sourceURL.resolvingSymlinksInPath()
        guard input.isFileURL, try fileType(input) == .typeRegular else { throw CocoaError(.fileReadUnsupportedScheme) }
        // A failed copy must never clean up an existing recording. Publish the
        // validated file with a non-replacing move, on the same volume.
        guard try fileType(destURL.deletingLastPathComponent()) == .typeDirectory else {
            throw LibraryError.invalidStorage
        }
        let staged = destURL.deletingLastPathComponent().appendingPathComponent(".vs-import-\(UUID()).wav")
        defer { try? fm.removeItem(at: staged) }
        let handle = try FileHandle(forReadingFrom: input)
        defer { try? handle.close() }
        let header = try handle.read(upToCount: 12) ?? Data()
        if header.count == 12, header.prefix(4) == Data("RIFF".utf8), header.suffix(4) == Data("WAVE".utf8) {
            try fm.copyItem(at: input, to: staged)
        } else {
            try convertToWAV(inputURL: input, outputURL: staged)
        }
        let analysis = try analyzeWAV(at: staged)
        let window = analysis.duration > 45.0 ? findBestWindow(at: staged, targetSeconds: 18.0) : (0.0, 0.0)
        try fm.moveItem(at: staged, to: destURL)
        return (analysis, window.0, window.1)
    }

    /// Quitting, or opening another library, passes false.
    func cancelTranscription(announcing: Bool = true) {
        guard isTranscribing else { return }
        transcriptionTask?.cancel()
        reportTranscriptionCancelled(announcing: announcing)
    }

    private func reportTranscriptionCancelled(announcing: Bool = true) {
        transcriptionTask = nil
        isTranscribing = false
        let message = "Transcription cancelled."
        statusBanner = message
        if announcing { announce(message) }
    }

    func autoTranscribeSelected() {
        guard let ref = selectedReference, !isTranscribing else { return }
        guard sourceIsAvailable(ref) else {
            reportProblem("The original recording is unavailable. Check the library drive and try again.")
            return
        }
        let sourceURL = audioURL(for: ref)
        let trimStart = ref.trimStart
        let trimEnd = ref.trimEnd
        isTranscribing = true
        errorBanner = nil
        statusBanner = "Transcribing active audio segment on-device…"

        let needsSlice = trimStart > 0 || trimEnd > 0 || ref.channels > 1
        let runTranscriber = transcriber
        transcriptionTask = Task {
            var tempSliceURL: URL?
            defer {
                if let tempSliceURL { try? FileManager.default.removeItem(at: tempSliceURL) }
            }
            do {
                let transcribeURL: URL
                if needsSlice {
                    let slice = temporaryDirectory.appendingPathComponent("vs-transcribe-\(UUID().uuidString).wav")
                    tempSliceURL = slice
                    // Slicing a long recording can take a while. Keep it off the main actor.
                    try await Task.detached(priority: .userInitiated) {
                        try Self.extractTrimmedWAV(inputURL: sourceURL, outputURL: slice, trimStart: trimStart, trimEnd: trimEnd)
                    }.value
                    try Task.checkCancellation()
                    transcribeURL = slice
                } else {
                    transcribeURL = sourceURL
                }

                let text = try await runTranscriber(transcribeURL)
                try Task.checkCancellation()
                guard self.isTranscribing else { return }
                self.transcriptionTask = nil
                guard let idx = self.references.firstIndex(where: { $0.id == ref.id }),
                      self.references[idx].trimStart == trimStart,
                      self.references[idx].trimEnd == trimEnd,
                      self.references[idx].transcript == ref.transcript else {
                    self.isTranscribing = false
                    self.statusBanner = "Reference changed during transcription. Kept your edits."
                    self.announceSuccess()
                    return
                }
                self.references[idx].transcript = text
                self.references[idx].confirmTranscript()
                self.saveLibrary(announcing: false)
                self.isTranscribing = false
                self.statusBanner = "Auto-transcription complete. Review and fix any word mismatches for peak cloning accuracy."
                self.announceSuccess()
            } catch is CancellationError {
                // Explicit cancellation already cleared this task. A new request
                // can own the busy state by the time slicing or recognition exits.
                guard !Task.isCancelled, self.isTranscribing else { return }
                self.reportTranscriptionCancelled()
            } catch {
                guard !Task.isCancelled, self.isTranscribing else { return }
                self.transcriptionTask = nil
                self.isTranscribing = false
                self.statusBanner = nil
                self.errorBanner = error.localizedDescription
                if (error as NSError).code == 1 { self.bannerAction = .openPrivacy(.speechRecognition) }
                self.announceFailure()
            }
        }
    }

    private func moveToTrash(_ url: URL) -> Bool {
        do {
            try FileManager.default.trashItem(at: url, resultingItemURL: nil)
            return true
        } catch {
            reportProblem("Could not move audio to Trash. " + error.localizedDescription)
            return false
        }
    }

    func deleteReference(_ ref: VoiceReference) {
        guard !isGenerating else { return }
        guard sourceIsAvailable(ref) else {
            reportProblem("The original recording is unavailable. Check the library drive and try again.")
            return
        }
        if isTranscribing && selectedReferenceId == ref.id { cancelTranscription() }
        guard moveToTrash(audioURL(for: ref)) else { return }
        references.removeAll(where: { $0.id == ref.id })
        if selectedReferenceId == ref.id {
            selectedReferenceId = references.first?.id
        }
        saveLibrary()
    }

    func deleteClip(_ clip: GeneratedClip) {
        // The unavailable-item confirmation only authorizes removal of the entry.
        // A file returned since launch must stay on disk.
        if unavailableClipIDs.remove(clip.id) == nil {
            guard let url = playableClipURL(clip), moveToTrash(url) else { return }
        }
        generatedClips.removeAll(where: { $0.id == clip.id })
        saveLibrary()
    }

    /// Core Audio may clamp the reported frame count to the bytes left after a
    /// truncated copy. Check the container length as well as decoding the tail.
    private nonisolated static func validateTake(_ url: URL, bytes: off_t) throws {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        guard let header = try handle.read(upToCount: 12), header.count == 12,
              header.suffix(4) == Data("WAVE".utf8) else { throw CocoaError(.fileReadCorruptFile) }
        if header.prefix(4) == Data("RIFF".utf8) {
            let size = header.withUnsafeBytes { UInt32(littleEndian: $0.loadUnaligned(fromByteOffset: 4, as: UInt32.self)) }
            guard off_t(size) + 8 <= bytes else { throw CocoaError(.fileReadCorruptFile) }
        }
        _ = try analyzeWAV(at: url)
    }

    /// The drive can't exchange two files, so an existing export can't be replaced safely.
    struct ReplacementUnsupported: LocalizedError {
        var errorDescription: String? { "This drive can’t safely replace an existing file. Export the clip with a new name." }
    }

    nonisolated static func exportWAV(from source: URL, to destination: URL,
                                      swap: (@Sendable (URL, URL) -> Int32)? = nil) throws {
        try Task.checkCancellation()
        guard let input = try SaveVersion(at: source) else { throw CocoaError(.fileReadNoSuchFile) }
        if source.resolvingSymlinksInPath() == destination.resolvingSymlinksInPath() {
            try validateTake(source, bytes: input.size)
            return
        }
        let directory = try SaveDirectory(containing: destination)
        let original = try SaveVersion(at: destination)
        let stage = destination.deletingLastPathComponent().appendingPathComponent(".voice-\(UUID()).wav")
        try FileManager.default.copyItem(at: source, to: stage)
        var discard = true
        defer { if discard { directory.discard(stage) } }
        guard let take = try SaveVersion(at: stage), take.size == input.size,
              try SaveVersion(at: source) == input else { throw CocoaError(.fileReadCorruptFile) }
        try Task.checkCancellation()
        try validateTake(stage, bytes: take.size)
        guard try SaveVersion(at: stage) == take, try SaveVersion(at: destination) == original else {
            throw CocoaError(.fileWriteFileExists)
        }
        try Task.checkCancellation()
        if let original {
            try FilePublication.inheritMetadata(from: destination, to: stage)
            try Task.checkCancellation()
            do {
                try directory.replace(stage, withVersion: take, at: destination, expecting: original, swap: swap)
            } catch let conflict as SaveDirectory.Conflict {
                discard = false
                throw conflict
            } catch let error as POSIXError where error.code == .ENOTSUP || error.code == .EINVAL {
                throw ReplacementUnsupported()
            }
        } else {
            try directory.publish(stage, to: destination)
        }
        discard = false
    }

    func exportClip(_ clip: GeneratedClip) {
        let panel = StudioPanel.save("Voice-\(clip.referenceName.replacingOccurrences(of: " ", with: "_")).wav",
            types: [.wav], title: "Export Clip", prompt: "Export",
            message: "Saves a 48 kHz, 24-bit mono WAV.")
        if panel.runModal() == .OK, let dest = panel.url {
            scheduleWrite { await self.export(clip, to: dest) }
        }
    }

    /// Tests stand in for a drive that can't exchange files.
    var exportSwap: (@Sendable (URL, URL) -> Int32)?

    /// Copies the clip off the main actor so a long take cannot stall the window.
    func export(_ clip: GeneratedClip, to dest: URL) async {
        guard let source = playableClipURL(clip) else { return }
        guard !Task.isCancelled else { return }
        let swap = exportSwap
        let writer = Task.detached(priority: .userInitiated) {
            Result { try Self.exportWAV(from: source, to: dest, swap: swap) }
        }
        let result = await withTaskCancellationHandler {
            await writer.value
        } onCancel: {
            writer.cancel()
        }
        switch result {
        case .failure(is CancellationError):
            return
        case .success:
            statusBanner = "Exported “\(dest.lastPathComponent)”."
            bannerAction = .showInFinder(dest)
            if let statusBanner { announce(statusBanner) }
            return
        case .failure(let error as CocoaError) where error.code == .fileReadCorruptFile:
            errorBanner = "The clip is incomplete or damaged. Restore the original or generate another take before exporting."
        case .failure(let error as ReplacementUnsupported):
            errorBanner = error.localizedDescription
        case .failure(let error):
            errorBanner = "Couldn’t export the clip. Check that the destination has free space and that you can write to it. (\(error.localizedDescription))"
        }
        announceFailure()
    }

    private func sourceIsAvailable(_ voice: VoiceReference) -> Bool {
        (try? Self.fileType(referencesDir)) == .typeDirectory && Self.isAvailableAudio(audioURL(for: voice))
    }

    func restore(_ clip: GeneratedClip) -> (script: String, settings: SynthesisSettings)? {
        guard let voice = references.first(where: { $0.id == clip.referenceId }),
              sourceIsAvailable(voice),
              var saved = clip.settings, saved.issue(for: clip.scriptText) == nil else {
            reportProblem("This clip’s original voice or settings are unavailable. You can still reuse its script.")
            return nil
        }
        // Values below the ICL floor in old clips always generated at 1.5.
        saved.repetitionPenalty = max(saved.repetitionPenalty, SynthesisSettings.penaltyRange.lowerBound)
        errorBanner = nil
        statusBanner = nil
        selectedReferenceId = voice.id
        saveLibrary()
        return (clip.scriptText, saved)
    }

    func generateSpeech(scriptText: String, settings: SynthesisSettings) {
        guard let ref = selectedReference else {
            reportProblem("Select or record a voice reference first.")
            return
        }
        guard !isGenerating else { return }
        guard sourceIsAvailable(ref) else {
            reportProblem("The original voice file is unavailable. Return it to VoiceData/references or import it again.")
            return
        }
        guard (try? Self.fileType(outputsDir)) == .typeDirectory else {
            reportProblem("The output folder is unavailable. Restore VoiceData/outputs and try again.")
            return
        }
        if let issue = ref.guidance ?? settings.issue(for: scriptText) {
            reportProblem(issue)
            return
        }
        let settings = settings.resolved(isMP3: ref.isMP3Source)
        let cleanedScript = scriptText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanedScript.isEmpty else {
            reportProblem("Enter the script you want your cloned voice to speak.")
            return
        }
        guard engineReady else {
            reportProblem(engineStatusMessage)
            bannerAction = .openEngineSetup
            return
        }

        errorBanner = nil
        statusBanner = nil
        lastGenerationFailure = nil
        lastRequest = (scriptText, settings, ref)
        cancellationRequested = false
        isGenerating = true
        generationStartedAt = Date()
        lastProgressAt = generationStartedAt
        generationProgress = 0
        generationMessage = "Starting the voice engine…"

        let tempDir = temporaryDirectory.appendingPathComponent("voiceshadows-\(UUID().uuidString)", isDirectory: true)
        let transcriptURL = tempDir.appendingPathComponent("transcript.txt")
        let scriptURL = tempDir.appendingPathComponent("script.txt")
        let outputFilename = "clone-\(UUID().uuidString.lowercased()).wav"
        let outputURL = outputsDir.appendingPathComponent(outputFilename)

        var createdTempDir = false
        do {
            try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: false,
                                                    attributes: [.posixPermissions: 0o700])
            createdTempDir = true
            try ref.transcript.write(to: transcriptURL, atomically: true, encoding: .utf8)
            try cleanedScript.write(to: scriptURL, atomically: true, encoding: .utf8)
        } catch {
            if createdTempDir { try? FileManager.default.removeItem(at: tempDir) }
            finishGeneration()
            generationMessage = ""
            errorBanner = "Couldn’t prepare the script. Check available disk space and access to the temporary folder. (\(error.localizedDescription))"
            bannerAction = .retryGeneration
            announceFailure()
            return
        }

        let pythonURL = runtimeDir.appendingPathComponent("venv/bin/python")
        var args = [
            engineScriptURL.path,
            "--reference", audioURL(for: ref).path,
            "--transcript-file", transcriptURL.path,
            "--script-file", scriptURL.path,
            "--output", outputURL.path,
            "--runtime-dir", runtimeDir.path,
            "--trim-start", String(ref.trimStart),
            "--trim-end", String(ref.trimEnd),
            "--temperature", String(format: "%.2f", settings.temperature),
            "--top-p", String(format: "%.2f", settings.topP),
            "--repetition-penalty", String(format: "%.2f", settings.repetitionPenalty),
            "--speed", String(format: "%.2f", settings.speed)
        ]
        if settings.cleanAudio {
            args.append("--clean-audio")
        }
        args.append(settings.mp3Optimize == true ? "--mp3-optimize" : "--no-mp3-optimize")
        if let seed = Int(settings.seedText.trimmingCharacters(in: .whitespacesAndNewlines)) {
            args.append(contentsOf: ["--seed", "\(seed)"])
        }
        args.append("--parent-pipe")

        let job = RenderJob(reference: ref, script: cleanedScript, settings: settings,
                            temporary: tempDir, output: outputURL)
        guard keepsEngineLoaded else {
            runEngine(job, python: pythonURL, arguments: args)
            return
        }
        // The same values the command line receives, rounded the same way.
        func rounded(_ value: Double) -> Double { (value * 100).rounded() / 100 }
        let request = EngineWorker.RenderRequest(
            reference: audioURL(for: ref).path, transcriptFile: transcriptURL.path, scriptFile: scriptURL.path,
            output: outputURL.path, trimStart: ref.trimStart, trimEnd: ref.trimEnd, cleanAudio: settings.cleanAudio,
            mp3Optimize: settings.mp3Optimize == true, temperature: rounded(settings.temperature),
            topP: rounded(settings.topP), repetitionPenalty: rounded(settings.repetitionPenalty),
            speed: rounded(settings.speed),
            seed: Int(settings.seedText.trimmingCharacters(in: .whitespacesAndNewlines)))
        runWarm(job, request: request)
    }

    var engineLaunch: EngineWorker.Launch {
        EngineWorker.Launch(python: runtimeDir.appendingPathComponent("venv/bin/python"),
                            engineScript: engineScriptURL, runtimeDir: runtimeDir)
    }

    func setKeepsEngineLoaded(_ keep: Bool) {
        defaults.set(keep, forKey: Self.keepEngineLoadedDefaultsKey)
        keepsEngineLoaded = keep
    }

    /// Frees the model at quit. The engine also exits on its own if the app goes away.
    func shutDownEngine() {
        engineWorker.shutDown()
    }

    private func runWarm(_ job: RenderJob, request: EngineWorker.RenderRequest) {
        renderingWarm = true
        let launch = engineLaunch
        Task {
            let outcome: EngineWorker.Outcome
            do {
                if cancellationRequested { throw CancellationError() }
                outcome = try await engineWorker.render(request, launch: launch) { event in
                    self.applyProgress(event)
                }
            } catch {
                try? FileManager.default.removeItem(at: job.temporary)
                concludeLaunchFailure(error)
                return
            }
            let temporary = job.temporary, output = job.output
            let analysis = await Task.detached(priority: .userInitiated) { () -> AudioAnalysis? in
                try? FileManager.default.removeItem(at: temporary)
                guard outcome.exitCode == 0, outcome.engineError == nil, Self.isAvailableAudio(output) else { return nil }
                return try? Self.analyzeWAV(at: output)
            }.value
            conclude(job, exitCode: outcome.exitCode, lastError: outcome.engineError,
                     diagnostics: outcome.diagnostics, analysis: analysis)
        }
    }

    private struct RenderJob: Sendable {
        let reference: VoiceReference
        let script: String
        let settings: SynthesisSettings
        let temporary: URL
        let output: URL
    }

    private func runEngine(_ job: RenderJob, python: URL, arguments: [String]) {
        let launched = Self.makeEngineProcess(executable: python, arguments: arguments)
        let process = launched.process
        let tempDir = job.temporary
        let outputURL = job.output
        Task.detached(priority: .userInitiated) {
            do {
                // Cancel can arrive before launch, during run(), or after the child
                // exits. Publish only a started process, then honor a queued cancel.
                if await self.cancellationRequested { throw CancellationError() }
                try process.run()
                await MainActor.run {
                    self.activeProcess = process
                    if self.cancellationRequested { self.stopWorker(process) }
                }
                let finished = await Self.follow(process, output: launched.output, diagnostics: launched.diagnostics) { event in
                    DispatchQueue.main.async { MainActor.assumeIsolated { self.applyProgress(event, from: process) } }
                }
                try? FileManager.default.removeItem(at: tempDir)

                let exitCode = process.terminationStatus
                let analysis = exitCode == 0 && finished.lastError == nil && Self.isAvailableAudio(outputURL)
                    ? try? Self.analyzeWAV(at: outputURL) : nil
                await self.conclude(job, exitCode: exitCode, lastError: finished.lastError,
                                    diagnostics: finished.diagnostics, analysis: analysis)
            } catch {
                try? FileManager.default.removeItem(at: tempDir)
                await self.concludeLaunchFailure(error)
            }
        }
    }

    /// Publishes a verified take or reports why there is none. A cancellation request wins.
    private func conclude(_ job: RenderJob, exitCode: Int32, lastError: String?, diagnostics: String,
                          analysis: AudioAnalysis?) {
        let outputURL = job.output
        let cancelled = cancellationRequested
        finishGeneration()
        if cancelled || exitCode == 130 || exitCode == 15 {
            _ = unlink(outputURL.path)
            reportCancellation()
        } else if let analysis, analysis.duration.isFinite, analysis.duration > 0,
                  analysis.peakDb > -96, analysis.channels == 1, analysis.sampleRate == 48000 {
            publish(job, duration: analysis.duration)
        } else {
            _ = unlink(outputURL.path)
            let reason = analysis?.peakDb == -96
                ? "The take was silent. Check the reference and try a different seed."
                : "The engine didn’t return playable 48 kHz mono audio. Try again."
            let message = lastError ?? (exitCode == 0 ? reason : nil)
            let failure = Self.generationFailure(engineMessage: message, diagnostics: diagnostics, exitCode: exitCode)
            lastGenerationFailure = failure.message
            errorBanner = failure.message
            bannerAction = failure.action
            announceFailure()
        }
    }

    private func concludeLaunchFailure(_ error: Error) {
        let cancelled = cancellationRequested
        finishGeneration()
        if cancelled {
            reportCancellation()
            return
        }
        let message = "The voice engine couldn’t start. Its Python environment may have moved or been removed. Run setup again for this engine folder. (\(error.localizedDescription))"
        lastGenerationFailure = message
        errorBanner = message
        bannerAction = .openEngineSetup
        announceFailure()
    }

    private func publish(_ job: RenderJob, duration dur: Double) {
        let clip = GeneratedClip(
            id: UUID(),
            referenceId: job.reference.id,
            referenceName: job.reference.name,
            scriptText: job.script,
            audioFilename: job.output.lastPathComponent,
            duration: dur,
            presetLabel: job.settings.preset.rawValue,
            createdAt: Date(),
            settings: job.settings
        )
        generatedClips.insert(clip, at: 0)
        guard saveLibrary(announcing: false) else {
            generationMessage = "Library not saved"
            errorBanner = Self.unsavedTake
            bannerAction = .showInFinder(job.output)
            announceFailure()
            return
        }
        generationProgress = 1.0
        generationMessage = "Done"
        statusBanner = "Generated a \(String(format: "%.1f", dur)) s take. Saved in Clips."
        bannerAction = .showInFinder(job.output)
        announceSuccess()
    }

    /// Follows a one-shot engine until it exits and returns its last error and diagnostics.
    ///
    /// Like the warm worker, the blocking pipe reads and the exit wait run on threads of their own,
    /// never on the shared concurrency pool, which they could otherwise hold for a whole render.
    /// Both streams are drained at once so verbose model logs can't stall generation. Once the
    /// engine exits, its output gets a short grace to finish: a process the engine left behind
    /// can inherit both streams and keep them open long after.
    private nonisolated static func follow(_ process: Process, output: Pipe, diagnostics: Pipe,
                                           onProgress: @escaping @Sendable (EngineEvent) -> Void) async
        -> (lastError: String?, diagnostics: String) {
        let tail = DiagnosticTail()
        let events = OneShotEvents()
        let errors = diagnostics.fileHandleForReading, stream = output.fileHandleForReading
        let drain = Thread { tail.drain(errors) }
        drain.name = "Voice engine diagnostics"
        drain.start()
        let reader = Thread {
            var framer = LineFramer()
            while true {
                let bytes = readWorkerChunk(stream)
                for line in framer.feed(bytes) {
                    guard let event = EngineEvent(line: line) else { continue }
                    if event.type == "error" {
                        events.record(error: event.message ?? "The voice engine reported an error.")
                    } else if event.type == "progress" {
                        onProgress(event)
                    }
                }
                if bytes.isEmpty { break }
            }
            events.finish()
        }
        reader.name = "Voice engine events"
        reader.start()
        return await withCheckedContinuation { continuation in
            let waiter = Thread {
                process.waitUntilExit()
                events.waitForEnd(timeout: .now() + 2)
                tail.waitForEnd(timeout: .now() + 0.25)
                continuation.resume(returning: (events.lastError, tail.text))
            }
            waiter.name = "Voice engine exit"
            waiter.start()
        }
    }

    /// A one-shot engine's progress counts only while its render is the one in progress.
    private func applyProgress(_ event: EngineEvent, from process: Process) {
        guard activeProcess === process else { return }
        applyProgress(event)
    }

    private func applyProgress(_ event: EngineEvent) {
        guard !cancellationRequested else { return }
        let completed = event.completed ?? 0
        let total = max(event.total ?? 1, 1)
        let fraction = max(0, min(0.99, Double(completed) / Double(total)))
        lastProgressAt = Date()
        generationProgress = max(generationProgress, fraction)
        generationMessage = completed >= total ? "Checking the generated audio…" : event.message ?? "Synthesizing…"
    }

    nonisolated static func makeEngineProcess(executable: URL, arguments: [String])
        -> (process: Process, output: Pipe, diagnostics: Pipe) {
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        let output = Pipe()
        let diagnostics = Pipe()
        process.standardOutput = output
        process.standardError = diagnostics
        // The app keeps the write end open until it exits. With --parent-pipe the engine
        // treats EOF as a cancel, so a quit, crash or force quit cannot orphan it.
        process.standardInput = Pipe()
        return (process, output, diagnostics)
    }

    private func finishGeneration() {
        cancellationDeadline?.cancel()
        cancellationDeadline = nil
        activeProcess = nil
        renderingWarm = false
        lastProgressAt = nil
        cancellationRequested = false
        isGenerating = false
        generationStartedAt = nil
    }

    private func reportCancellation() {
        generationProgress = 0
        generationMessage = "Cancelled"
        statusBanner = "Generation cancelled. Nothing was saved."
        announce("Generation cancelled. Nothing was saved.")
    }

    func cancelGeneration() {
        guard isGenerating, !cancellationRequested else { return }
        cancellationRequested = true
        generationMessage = "Cancelling…"
        if renderingWarm {
            engineWorker.cancel()
        } else if let activeProcess {
            stopWorker(activeProcess)
        }
    }

    // A model call can delay Python's signal handler. Only escalate a user
    // cancellation, and only while this exact launched child is still active.
    private func stopWorker(_ worker: Process) {
        guard worker.isRunning else { return }
        worker.terminate()
        cancellationDeadline = Task { [weak self, weak worker] in
            do { try await Task.sleep(for: .seconds(2)) }
            catch { return }
            guard let self, let worker, self.cancellationRequested,
                  self.activeProcess === worker, worker.isRunning, worker.processIdentifier > 0 else { return }
            if Darwin.kill(worker.processIdentifier, SIGKILL) != 0 && errno != ESRCH {
                self.generationMessage = "Couldn’t stop the engine. Waiting for it to exit…"
                self.announce(self.generationMessage)
            }
        }
    }

    func retryLastGeneration() {
        guard let lastRequest, !isGenerating else { return }
        guard selectedReference == lastRequest.voice else {
            reportProblem("The voice or its details changed. Review the current voice in Create Speech before generating again.")
            return
        }
        generateSpeech(scriptText: lastRequest.script, settings: lastRequest.settings)
    }

    /// Plain-language failure with the next step. The engine's own message is already written
    /// for people; raw diagnostics are trimmed to their last line.
    nonisolated static func generationFailure(engineMessage: String?, diagnostics: String, exitCode: Int32)
        -> (message: String, action: BannerAction) {
        if let engineMessage, !engineMessage.isEmpty {
            let setup = ["setup.sh", "Set up the local voice engine", "Qwen3-TTS Base checkpoint", "tokenizer", "reference encoder"]
            let needsSetup = setup.contains { engineMessage.localizedCaseInsensitiveContains($0) }
            return ("Generation failed: \(engineMessage)", needsSetup ? .openEngineSetup : .retryGeneration)
        }
        let lastLine = diagnostics.split(whereSeparator: \.isNewline).last.map(String.init)?
            .trimmingCharacters(in: .whitespaces) ?? ""
        if lastLine.localizedCaseInsensitiveContains("ModuleNotFoundError") || lastLine.localizedCaseInsensitiveContains("No module named") {
            return ("The voice engine is missing Python packages. Run setup again for this engine folder.", .openEngineSetup)
        }
        let detail = lastLine.isEmpty ? "exit code \(exitCode)" : String(lastLine.suffix(240))
        return ("Generation stopped unexpectedly (\(detail)). Try again. If it keeps happening, run setup again.", .retryGeneration)
    }

    /// Recognize only our exact scratch names and expected contents. Never recursively
    /// delete a directory based on its prefix, even when its modification time is old.
    nonisolated static func removeStaleTemporaryFiles(temporary: URL, outputs: URL, references: URL? = nil,
                                                      olderThan age: TimeInterval = 600, now: Date = Date()) -> Int {
        let fm = FileManager.default
        var removed = 0
        func isStale(_ url: URL, _ type: FileAttributeType) -> Bool {
            guard let attrs = try? fm.attributesOfItem(atPath: url.path),
                  attrs[.type] as? FileAttributeType == type,
                  let modified = attrs[.modificationDate] as? Date else { return false }
            return now.timeIntervalSince(modified) > age
        }
        func prune(_ url: URL, allowing names: Set<String>) {
            guard isStale(url, .typeDirectory),
                  let items = try? fm.contentsOfDirectory(at: url, includingPropertiesForKeys: nil),
                  items.allSatisfy({ names.contains($0.lastPathComponent) && isStale($0, .typeRegular) })
            else { return }
            for item in items { _ = unlink(item.path) }
            if rmdir(url.path) == 0 { removed += 1 }
        }
        for folder in [temporary, outputs, references].compactMap({ $0 }) {
            guard (try? fileType(folder)) == .typeDirectory,
                  let items = try? fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) else { continue }
            for item in items {
                let name = item.lastPathComponent
                if folder == outputs {
                    // Python tempfile.TemporaryDirectory adds eight lowercase letters, digits or underscores.
                    if name.wholeMatch(of: /\.voiceshadows-[a-z0-9_]{8}/) != nil {
                        prune(item, allowing: ["cloned.wav"])
                    }
                } else if folder == temporary, name.hasPrefix("voiceshadows-"),
                          UUID(uuidString: String(name.dropFirst("voiceshadows-".count))) != nil {
                    prune(item, allowing: ["transcript.txt", "script.txt"])
                } else {
                    let prefixes = folder == temporary ? ["vs-transcribe-", "vs-preview-"] : [".vs-import-"]
                    guard let prefix = prefixes.first(where: { name.hasPrefix($0) }), name.hasSuffix(".wav"),
                          UUID(uuidString: String(name.dropFirst(prefix.count).dropLast(4))) != nil,
                          isStale(item, .typeRegular) else { continue }
                    if unlink(item.path) == 0 { removed += 1 }
                }
            }
        }
        return removed
    }

    // MARK: - Persistence

    private nonisolated static func fileType(_ url: URL) throws -> FileAttributeType? {
        do {
            return try FileManager.default.attributesOfItem(atPath: url.path)[.type] as? FileAttributeType
        } catch CocoaError.fileReadNoSuchFile {
            return nil
        }
    }

    private nonisolated static func isAvailableAudio(_ url: URL) -> Bool {
        (try? fileType(url)) == .typeRegular && FileManager.default.isReadableFile(atPath: url.path)
    }

    func playableClipURL(_ clip: GeneratedClip) -> URL? {
        let url = audioURL(for: clip)
        guard (try? Self.fileType(outputsDir)) == .typeDirectory, Self.isAvailableAudio(url) else {
            reportProblem("This take is unavailable. Return its WAV to VoiceData/outputs and try again.")
            return nil
        }
        return url
    }

    private struct LibrarySnapshot: Codable {
        /// Raise this when an earlier build would lose something it doesn't know about.
        static let currentVersion = 1
        /// Missing in libraries saved before indexes had versions.
        var version: Int? = currentVersion
        var references: [VoiceReference]
        var generatedClips: [GeneratedClip]
        var selectedReferenceId: UUID?
        var recoveredTakes: [String]?

        /// Everything but the selection, in a form that compares exactly.
        var work: Data? {
            var copy = self
            copy.version = nil
            copy.selectedReferenceId = nil
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            return try? encoder.encode(copy)
        }

        func validate() throws {
            func validName(_ name: String) -> Bool {
                !name.isEmpty && name != "." && name != ".." && !name.unicodeScalars.contains("/") && !name.unicodeScalars.contains("\0")
            }
            guard Set(references.map(\.id)).count == references.count,
                  Set(generatedClips.map(\.id)).count == generatedClips.count,
                  references.allSatisfy({ validName($0.audioFilename) && $0.duration > 0 &&
                      (0...$0.duration).contains($0.trimStart) && (0...$0.duration).contains($0.trimEnd) &&
                      $0.trimStart < $0.segmentEnd }),
                  generatedClips.allSatisfy({ validName($0.audioFilename) && $0.duration >= 0 })
            else { throw LibraryError.invalidMetadata }
        }
    }

    private nonisolated static func isNewer(_ data: Data) -> Bool {
        guard let top = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let version = top["version"], !(version is NSNull) else { return false }
        return (version as? Int).map { $0 > LibrarySnapshot.currentVersion } ?? true
    }

    private nonisolated static func decodeIndex(_ data: Data) throws -> LibrarySnapshot {
        // A newer layout may not decode here at all, so look at the version alone first.
        guard !isNewer(data) else { throw LibraryError.newerVersion }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let snapshot = try decoder.decode(LibrarySnapshot.self, from: data)
        try snapshot.validate()
        return snapshot
    }

    private nonisolated static func previousIndexURL(in dataRoot: URL) -> URL {
        dataRoot.appendingPathComponent("library.json.previous")
    }

    /// The previous index, if it is a regular file this version can open.
    private nonisolated static func previousIndex(in dataRoot: URL) throws -> Data {
        let url = previousIndexURL(in: dataRoot)
        guard try fileType(url) == .typeRegular else { throw CocoaError(.fileReadNoSuchFile) }
        let data = try Data(contentsOf: url)
        _ = try decodeIndex(data)
        return data
    }

    /// Returns the name the unreadable index was kept under, or nil if there was none to keep.
    private nonisolated static func restorePreviousIndex(in dataRoot: URL) throws -> String? {
        let previous = try previousIndex(in: dataRoot)
        let index = dataRoot.appendingPathComponent("library.json")
        var kept: URL?
        if let type = try fileType(index) {
            guard type == .typeRegular else { throw LibraryError.invalidStorage }
            let current = try Data(contentsOf: index)
            guard !isNewer(current) else { throw LibraryError.newerVersion }
            // The person may have repaired it since.
            if (try? decodeIndex(current)) != nil { return nil }
            let copy = FilePublication.available(dataRoot.appendingPathComponent("library-unreadable.json"))
            try FileManager.default.copyItem(at: index, to: copy)
            kept = copy
        }
        try previous.write(to: index, options: .atomic)
        return kept?.lastPathComponent
    }

    /// Keeps the index about to be replaced, but only if it could be opened again. Returns false
    /// when there is nothing to save, and throws rather than replace another copy's changes.
    private func prepareIndex(replacedBy next: Data) throws -> Bool {
        guard let current = try? Data(contentsOf: libraryFileURL), current != next else { return true }
        if current != savedIndex {
            let other: LibrarySnapshot
            do { other = try Self.decodeIndex(current) }
            catch LibraryError.newerVersion { throw LibraryError.newerVersion }
            catch { return true }
            // Which voice is selected is not worth a question.
            let base = try savedIndex.map(Self.decodeIndex) ?? LibrarySnapshot(references: [], generatedClips: [])
            if other.work != base.work {
                if (try? Self.decodeIndex(next))?.work == base.work { return false }
                throw LibraryError.changedElsewhere
            }
        }
        let url = Self.previousIndexURL(in: dataRoot)
        guard let type = try? Self.fileType(url) ?? .typeRegular, type == .typeRegular else { return true }
        // The current changes matter more than the older copy. Save them even if this fails.
        try? current.write(to: url, options: .atomic)
        return true
    }

    /// Never replaces a file. Returns the name used.
    private func setAside(_ index: Data, as name: String) throws -> String {
        let url = FilePublication.available(dataRoot.appendingPathComponent(name))
        try index.write(to: url, options: .withoutOverwriting)
        return url.lastPathComponent
    }

    /// Saves the library as it is here and keeps the other copy's version beside it.
    func keepThisLibrary() {
        guard libraryChangedElsewhere else { return }
        do {
            let other = try Data(contentsOf: libraryFileURL)
            let kept = try setAside(other, as: "library-other-copy.json")
            savedIndex = (try? Self.decodeIndex(other)) == nil ? nil : other
            guard saveLibrary() else { return }
            statusBanner = "Saved this version. The other one was kept as “\(kept)”."
            announceSuccess()
        } catch {
            reportProblem("The other version could not be kept, so nothing was saved. " + error.localizedDescription)
        }
    }

    /// Opens the other copy's version and keeps the library as it is here beside it.
    func openOtherLibrary() async {
        guard libraryChangedElsewhere, libraryReady, !isGenerating, !pendingFileWork else { return }
        do {
            let kept = try setAside(encodedIndex().data, as: "library-this-copy.json")
            pendingEdit?.cancel()
            pendingEdit = nil
            cancelTranscription(announcing: false)
            libraryChangedElsewhere = false
            saveFailure = nil
            errorBanner = nil
            statusBanner = nil
            libraryReady = false
            await openLibrary()
            guard libraryReady else { return }
            reportOnOpening("Opened the other version. This one was kept as “\(kept)”.")
        } catch {
            reportProblem("This version could not be kept, so nothing was changed. " + error.localizedDescription)
        }
    }

    private func encodedIndex() throws -> (data: Data, valid: Bool) {
        let snap = LibrarySnapshot(
            references: references + unavailableReferences,
            generatedClips: generatedClips,
            selectedReferenceId: selectedReferenceId,
            recoveredTakes: recoveredTakes.isEmpty ? nil : recoveredTakes
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return (try encoder.encode(snap), (try? snap.validate()) != nil)
    }

    // One deadline per burst, even during uninterrupted typing. Save the latest
    // state, never an old snapshot that could resurrect a removed voice.
    private func scheduleTextSave() {
        guard pendingEdit == nil else { return }
        pendingEdit = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(350)) }
            catch { return }
            self?.saveLibrary()
        }
    }

    @discardableResult
    func flushPendingEdits() -> Bool {
        guard pendingEdit != nil || saveFailure != nil else { return true }
        return saveLibrary()
    }

    /// A new failure is spoken once, not on every retry. A job that speaks its own result passes false.
    @discardableResult
    func saveLibrary(announcing: Bool = true) -> Bool {
        guard libraryReady else { return false }
        pendingEdit?.cancel()
        pendingEdit = nil
        do {
            let next = try encodedIndex()
            if try prepareIndex(replacedBy: next.data) {
                try next.data.write(to: libraryFileURL, options: .atomic)
                savedIndex = next.valid ? next.data : nil
            }
            libraryChangedElsewhere = false
            if let failure = saveFailure {
                if errorBanner == failure || generationMessage == "Library not saved" && errorBanner == Self.unsavedTake {
                    errorBanner = nil
                }
                if generationMessage == "Library not saved" {
                    generationMessage = "Done"
                    generationProgress = 1
                }
                saveFailure = nil
            }
            return true
        } catch {
            var reason = error.localizedDescription
            if case LibraryError.newerVersion = error { reason = Self.newerLibrary + " Quit and update Shadow Studio." }
            if case LibraryError.changedElsewhere = error {
                libraryChangedElsewhere = true
                reason = "Another copy of Shadow Studio changed it. Your changes are still here. Choose which version to use. Both are kept."
            } else {
                libraryChangedElsewhere = false
            }
            let message = "Could not save library. " + reason
            let isNew = saveFailure != message
            saveFailure = message
            errorBanner = message
            if announcing && isNew { announce(message) }
            return false
        }
    }

    private struct OpenedLibrary {
        var index: Data?
        var library: LibrarySnapshot
        var unavailableReferences: [VoiceReference]
        var unavailableClipIDs: Set<UUID>
    }

    private nonisolated static func readLibrary(dataRoot: URL, engineScript: URL, requireEngineSource: Bool) throws -> OpenedLibrary {
        let fm = FileManager.default
        let libraryFileURL = dataRoot.appendingPathComponent("library.json")
        let referencesDir = dataRoot.appendingPathComponent("references", isDirectory: true)
        let outputsDir = dataRoot.appendingPathComponent("outputs", isDirectory: true)
        if requireEngineSource && !fm.fileExists(atPath: engineScript.path) { throw LibraryError.missingProject }
        // A relocated project or library is supported. Beneath the library
        // root the registry and audio directories must be ordinary entries.
        for folder in [referencesDir, outputsDir] {
            if let type = try fileType(folder), type != .typeDirectory { throw LibraryError.invalidStorage }
        }
        var snapshot: LibrarySnapshot
        var index: Data?
        if let type = try fileType(libraryFileURL) {
            guard type == .typeRegular else { throw LibraryError.invalidStorage }
            let data = try Data(contentsOf: libraryFileURL)
            snapshot = try decodeIndex(data)
            index = data
        } else if (try? previousIndex(in: dataRoot)) != nil {
            // Starting empty here would soon replace the previous copy too.
            throw LibraryError.missingIndex
        } else {
            snapshot = LibrarySnapshot(references: [], generatedClips: [], selectedReferenceId: nil)
        }
        for folder in [referencesDir, outputsDir] {
            var isDirectory: ObjCBool = false
            if !fm.fileExists(atPath: folder.path, isDirectory: &isDirectory) {
                try fm.createDirectory(at: folder, withIntermediateDirectories: true)
            } else if !isDirectory.boolValue {
                throw CocoaError(.fileWriteFileExists)
            }
        }
        // Missing files may be temporary. Preserve their metadata on every save.
        let missingReferences = snapshot.references.filter {
            !isAvailableAudio(referencesDir.appendingPathComponent($0.audioFilename))
        }
        let hidden = Set(missingReferences.map(\.id))
        snapshot.references.removeAll { hidden.contains($0.id) }
        let missingClips = snapshot.generatedClips.filter {
            !isAvailableAudio(outputsDir.appendingPathComponent($0.audioFilename))
        }
        return OpenedLibrary(index: index, library: snapshot, unavailableReferences: missingReferences,
                             unavailableClipIDs: Set(missingClips.map(\.id)))
    }
}

/// The error a one-shot engine reported, and when its event stream ended.
private final class OneShotEvents: @unchecked Sendable {
    private let lock = NSLock()
    private var error: String?
    private let ended = DispatchSemaphore(value: 0)

    var lastError: String? { lock.withLock { error } }

    func record(error message: String) { lock.withLock { error = message } }

    func finish() { ended.signal() }

    func waitForEnd(timeout: DispatchTime) { _ = ended.wait(timeout: timeout) }
}
