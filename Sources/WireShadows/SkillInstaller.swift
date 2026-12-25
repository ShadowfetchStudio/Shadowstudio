import Darwin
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
        guard file.isFileURL else { throw CocoaError(.fileWriteUnsupportedScheme) }
        let folder = file.deletingLastPathComponent()
        var folderInfo = stat()
        if lstat(folder.path, &folderInfo) != 0 {
            guard errno == ENOENT else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true,
                                                    attributes: [.posixPermissions: 0o700])
        } else if folderInfo.st_mode & S_IFMT != S_IFDIR {
            throw CocoaError(.fileWriteNoPermission)
        }
        let dirFD = open(folder.path, O_RDONLY | O_DIRECTORY | O_CLOEXEC | O_NOFOLLOW)
        guard dirFD >= 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        defer { close(dirFD) }

        let name = file.lastPathComponent
        var existing = stat()
        let exists = fstatat(dirFD, name, &existing, AT_SYMLINK_NOFOLLOW) == 0
        if exists {
            guard existing.st_mode & S_IFMT == S_IFREG else { throw CocoaError(.fileWriteNoPermission) }
            if !overwrite { return false }
        } else if errno != ENOENT {
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }

        let stage = ".skill-" + UUID().uuidString
        let stageFD = openat(dirFD, stage, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, mode_t(0o600))
        guard stageFD >= 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        var staged = true
        let handle = FileHandle(fileDescriptor: stageFD, closeOnDealloc: true)
        defer {
            if staged { _ = unlinkat(dirFD, stage, 0) }
            try? handle.close()
        }
        try handle.write(contentsOf: Data(text.utf8))
        try handle.synchronize()

        if !overwrite {
            if renameatx_np(dirFD, stage, dirFD, name, UInt32(RENAME_EXCL)) == 0 {
                staged = false
                return true
            }
            if errno == EEXIST { return false }
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }
        var current = stat()
        if fstatat(dirFD, name, &current, AT_SYMLINK_NOFOLLOW) == 0 {
            guard current.st_mode & S_IFMT == S_IFREG else { throw CocoaError(.fileWriteNoPermission) }
        } else if errno != ENOENT {
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }
        guard renameatx_np(dirFD, stage, dirFD, name, 0) == 0 else {
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }
        staged = false
        return true
    }
}
