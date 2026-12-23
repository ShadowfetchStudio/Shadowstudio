import StudioKit
import VideoShadowsCore

/// Speaks one result for each finished or failed job. Progress is never spoken, and neither is a job the customer stopped.
@MainActor final class ImportAnnouncements {
    private let announcer: StudioAnnouncer
    /// Running tasks that already spoke a result, and whether it was a failure.
    private var spoken: [String: Bool] = [:]
    /// A library problem that was the last thing said.
    private var problem: String?

    init(_ announcer: StudioAnnouncer) { self.announcer = announcer }

    func say(_ title: String, _ detail: String = "") {
        // The action that finds a problem fails right after it, for the same reason. The reason is said once.
        let detail = detail == problem ? "" : detail
        problem = nil
        let line = detail.split(whereSeparator: \.isNewline).first.map(String.init) ?? ""
        announcer.announce(line.isEmpty ? title : "\(title) \(line)")
    }

    func libraryProblem(_ message: String) {
        say(message)
        problem = message
    }

    /// A message on screen already speaks this task's failure.
    func failureShown(in task: String) {
        spoken[task] = true
        problem = nil
    }

    func downloadFinished(_ title: String?, in task: String) {
        spoken[task] = spoken[task] ?? false
        say(title.map { "Downloaded \($0)." } ?? "Download finished.")
    }

    func downloadFailed(_ title: String?, _ error: String, in task: String) {
        spoken[task] = true
        say(title.map { "\($0) was not downloaded." } ?? "A download failed.", error)
    }

    func finished(_ task: String, kind: String, status: String, found: Int, unread: Int) {
        let failureSpoken = spoken.removeValue(forKey: task)
        guard status != "cancelled", failureSpoken != true else { return }
        if kind == "inspect" {
            // An empty result is explained by a message on screen.
            let items = found > 0 ? "Found \(found) item\(found == 1 ? "" : "s")." : ""
            let errors = unread > 0 ? "\(unread) address\(unread == 1 ? "" : "es") couldn’t be read." : ""
            return say([items, errors].filter { !$0.isEmpty }.joined(separator: " "))
        }
        guard let name = Self.names[kind] else { return }
        if status != "completed" {
            say(status == "partial" ? "\(name) finished with problems." : "\(name) failed.")
        } else if failureSpoken == nil, !["run", "clip", "verify"].contains(kind) {
            // Clips and checks post their own success. A queue run with nothing to do has no result.
            say("\(name) finished.")
        }
    }

    func reset() { spoken = [:] }

    private static let names = [
        "run": "Downloading", "quick_download": "Quick Download", "clip": "Clip export", "transcribe": "Transcription",
        "verify": "Verification", "relink": "Relinking", "import_bundles": "Import", "export_collection": "Collection export",
        "export_excerpts": "Excerpt export", "doctor": "The tool check", "correct_transcript": "Saving the transcript",
    ]
}
