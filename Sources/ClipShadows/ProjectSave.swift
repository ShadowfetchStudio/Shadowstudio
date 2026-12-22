import Foundation
import Synchronization

/// A single immutable snapshot. If a switch or quit races an autosave, both callers
/// receive the same result. Neither writer needs a callback on the main actor to finish.
final class ProjectSave: Sendable {
    struct Outcome: Sendable {
        let revision: ProjectLibrary.Revision?
        let failure: String?
    }

    let generation: Int
    private let project: ClipProject
    private let base: ProjectLibrary.Revision?
    private let library: ProjectLibrary?
    private let result = Mutex<Outcome?>(nil)

    init(project: ClipProject, base: ProjectLibrary.Revision?, library: ProjectLibrary?, generation: Int) {
        self.project = project
        self.base = base
        self.library = library
        self.generation = generation
    }

    func finish() -> Outcome {
        result.withLock { value in
            if let value { return value }
            let saved = persist()
            value = saved
            return saved
        }
    }

    private func persist() -> Outcome {
        guard let library else {
            return Outcome(revision: nil, failure: "Couldn’t save changes. The library is unavailable. Your work is still open. Export anything you need, then check the library’s drive and restart Shadow Studio.")
        }
        var written: ProjectLibrary.Revision?
        do {
            let saved = try base.map { try library.save(project, replacing: $0) } ?? library.create(project)
            written = saved
            try library.activate(saved)
            return Outcome(revision: saved, failure: nil)
        } catch {
            // The project file may have succeeded even if the current-project pointer failed.
            // Retrying must use the bytes now on disk, especially for a first save.
            return Outcome(revision: written, failure: Self.explain(error, library: library))
        }
    }

    /// Nothing tries again until the next edit or Save, so the message must not promise it.
    static func explain(_ error: Error, library: ProjectLibrary) -> String {
        let start = "Couldn’t save changes. \(EditorError.sentence(error)) Your work is still open."
        if error is EditorError { return start }
        // Only the project’s own file is in the way, so a copy can be saved beside it.
        let copy = (error as? CocoaError)?.code == .fileWriteFileExists
            || (ExportFailure.isMissing(error) && FileManager.default.fileExists(atPath: library.projects.path))
        return start + (copy ? " Choose Save a Copy to keep it." : " Keep Shadow Studio open. "
            + EditorError.libraryStep(error, then: "choose Save"))
    }
}
