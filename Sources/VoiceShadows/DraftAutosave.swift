import AppKit
import StudioKit
import Combine
import Foundation

/// What Create Speech needs to pick up where the person left off.
struct CreateSpeechDraft: Codable, Equatable, Sendable {
    var version = 1
    var script: String
    var settings: SynthesisSettings
    var voiceID: UUID?
    /// The time of the edit, kept monotonic when the system clock is adjusted.
    var editedAt: Date
}

/// The draft file in Application Support. Writes are atomic and readable only by the user.
struct DraftFile: Sendable {
    let url: URL

    nonisolated static var standard: DraftFile {
        DraftFile(url: StudioLocations.standardSupportFolder().appendingPathComponent("CreateSpeechDraft.json"))
    }

    // Limit memory use on a corrupt file. A larger script can still be saved explicitly.
    private let limit = 32 * 1024 * 1024
    private struct Oversized: LocalizedError {
        var errorDescription: String? { "This draft exceeds the 32 MB autosave limit. Save the script to a file." }
    }

    private func decode(_ data: Data) -> CreateSpeechDraft? {
        guard let draft = try? JSONDecoder().decode(CreateSpeechDraft.self, from: data), draft.version == 1 else { return nil }
        return draft
    }

    func read() -> CreateSpeechDraft? {
        guard let data = try? PrivateFile(url).read(limit: limit) else { return nil }
        return decode(data)
    }

    var unreadableURL: URL {
        url.deletingLastPathComponent().appendingPathComponent(url.deletingPathExtension().lastPathComponent + "-unreadable.json")
    }

    /// A clock is not a revision. Only change the draft this editor actually saw.
    @discardableResult
    func write(_ draft: CreateSpeechDraft?, replacing previous: CreateSpeechDraft? = nil) throws -> Bool {
        let file: PrivateFile
        do { file = try PrivateFile(url, create: draft != nil) }
        catch let error as POSIXError where error.code == .ENOENT && draft == nil { return true }
        return try file.locked {
            let data = try file.read(limit: limit)
            let stored = data.flatMap(decode)
            guard stored == previous else { return false }
            // Swift considers canonically equivalent spellings equal. A writer
            // that changed the exact UTF-8 representation still made an edit.
            if let stored, let previous, !stored.script.utf8.elementsEqual(previous.script.utf8) { return false }
            guard (draft?.script.utf8.count ?? 0) <= limit else { throw Oversized() }
            let encoded = try draft.map { try JSONEncoder().encode($0) }
            guard (encoded?.count ?? 0) <= limit else { throw Oversized() }
            if data != nil && stored == nil {
                // Preserve unrecognized or damaged data byte for byte, including unknown keys.
                try file.preserve(as: unreadableURL)
            }
            if let encoded { try file.publish(encoded) }
            else { try file.remove() }
            return true
        }
    }
}

/// Saves the Create Speech draft about a second after the last change, when the app moves to the
/// background and at quit, and restores it at launch. An explicit save or discard clears it.
@MainActor
final class DraftAutosave {
    let file: DraftFile
    let delay: Duration
    private weak var session: StudioSession?
    private weak var store: WorkspaceStore?
    private var pendingSave: Task<Void, Never>?
    private var dirty = false
    private var previous: CreateSpeechDraft?
    private var editedAt: Date?
    private var subscriptions: Set<AnyCancellable> = []
    private var observers: [NSObjectProtocol] = []
    private(set) var lastError: String? {
        didSet {
            guard lastError != oldValue else { return }
            session?.draftSaveError = lastError
            if let lastError { store?.announce("Draft not saved. " + lastError) }
        }
    }

    init(file: DraftFile = .standard, delay: Duration = .seconds(1)) {
        self.file = file
        self.delay = delay
    }

    /// Restores a saved draft into an empty editor, then saves later changes.
    /// Returns whether a draft was restored.
    @discardableResult
    func start(session: StudioSession, store: WorkspaceStore) -> Bool {
        guard self.session == nil else { return false }
        self.session = session
        self.store = store
        var restored = false
        if session.script.isEmpty, let draft = file.read(), !draft.script.isEmpty {
            session.script = draft.script
            session.settings = draft.settings
            if let id = draft.voiceID, store.references.contains(where: { $0.id == id }) {
                store.selectedReferenceId = id
            }
            previous = draft
            restored = true
        }
        // Published values announce changes before they apply. Only schedule here and read the
        // current values when saving. Skip the initial values each publisher replays.
        let changes = [
            session.$script.dropFirst().map { _ in () }.eraseToAnyPublisher(),
            session.$settings.dropFirst().map { _ in () }.eraseToAnyPublisher(),
            store.$selectedReferenceId.dropFirst().map { _ in () }.eraseToAnyPublisher(),
        ]
        for change in changes {
            change.sink { [weak self] in self?.noteChange() }.store(in: &subscriptions)
        }
        // Editors can already contain text when the library finishes opening.
        // The skipped initial publication was then a real edit, not a restored copy.
        if !restored && !session.script.isEmpty { noteChange() }
        for name in [NSApplication.willResignActiveNotification, NSApplication.willTerminateNotification] {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) { [weak self] _ in
                MainActor.assumeIsolated { _ = self?.flush() }
            })
        }
        return restored
    }

    func stop() {
        pendingSave?.cancel()
        pendingSave = nil
        subscriptions.removeAll()
        for observer in observers { NotificationCenter.default.removeObserver(observer) }
        observers.removeAll()
    }

    var hasUnsavedChanges: Bool { dirty }

    private func noteChange() {
        dirty = true
        editedAt = max(Date(), previous?.editedAt ?? .distantPast)
        pendingSave?.cancel()
        let delay = delay
        pendingSave = Task { [weak self] in
            do { try await Task.sleep(for: delay) } catch { return }
            _ = self?.flush()
        }
    }

    /// Saves outstanding changes now. Returns whether the current draft is safely on disk (or
    /// there is nothing to keep).
    @discardableResult
    func flush() -> Bool {
        pendingSave?.cancel()
        pendingSave = nil
        guard dirty else { return lastError == nil }
        guard let session, let store else { return false }
        let draft = CreateSpeechDraft(script: session.script, settings: session.settings,
                                      voiceID: store.selectedReferenceId, editedAt: editedAt ?? Date())
        do {
            let next = draft.script.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : draft
            guard try file.write(next, replacing: previous) else {
                lastError = "Another window changed the saved draft. Choose Save Script to keep this copy."
                return false
            }
            previous = next
            dirty = false
            lastError = nil
            return true
        } catch {
            lastError = error.localizedDescription
            return false
        }
    }

    /// Forgets the draft after the person saved it elsewhere or chose to discard it.
    func discard() {
        pendingSave?.cancel()
        pendingSave = nil
        dirty = false
        lastError = nil
        do {
            if previous != nil { _ = try file.write(nil, replacing: previous) }
            previous = nil
        } catch {
            lastError = error.localizedDescription
        }
    }
}
