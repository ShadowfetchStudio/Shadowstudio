import Foundation
import StudioKit

/// Explicit installation only. Custom files are never replaced unless the user explicitly updates them.
enum SkillInstaller {
    /// Where the agents on this Mac look for skills. The folders are the person's own, and
    /// a skill names one app's address and token, so a test copy has none.
    static func folders(home: URL = FileManager.default.homeDirectoryForCurrentUser,
                        app: String? = Bundle.main.bundleIdentifier) -> [URL] {
        guard StudioCopy.isShipped(app) else { return [] }
        return [".hermes/skills/wireshadows", ".agents/skills/wireshadows"].map { home.appendingPathComponent($0, isDirectory: true) }
    }

    static let testCopyNote = "This is a test copy of Shadow Studio. It can’t install or update agent skills, because agents on this Mac would then use it instead of the installed app."

    /// Writes the skill into each folder and says what happened.
    static func install(_ text: String, in folders: [URL], overwrite: Bool) -> String {
        guard !folders.isEmpty else { return testCopyNote }
        var installed = 0, preserved = 0, failed = 0
        for folder in folders {
            do {
                if try install(text, at: folder.appendingPathComponent("SKILL.md"), overwrite: overwrite) { installed += 1 }
                else { preserved += 1 }
            } catch { failed += 1 }
        }
        return "Agent skills: \(installed) \(overwrite ? "updated" : "installed"), \(preserved) existing files preserved, \(failed) failed."
    }

    static func install(_ text: String, at file: URL, overwrite: Bool = false) throws -> Bool {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        if overwrite {
            try Data(text.utf8).write(to: file, options: .atomic)
            return true
        }
        do {
            try Data(text.utf8).write(to: file, options: .withoutOverwriting)
            return true
        } catch let error as CocoaError where error.code == .fileWriteFileExists {
            return false
        }
    }
}
