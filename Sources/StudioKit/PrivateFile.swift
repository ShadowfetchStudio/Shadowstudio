import Foundation
import Darwin

/// One small, app-owned file. Use a fresh instance for each operation. A lock
/// serializes Studio copies and every lookup stays in the same open folder.
package final class PrivateFile {
    private let directory: Int32
    private let name: String
    private var observed: Identity?

    private struct Identity: Equatable {
        let device: dev_t
        let inode: ino_t
        let size: off_t
        let seconds: Int
        let nanoseconds: Int

        init(_ info: stat) throws {
            guard info.st_mode & S_IFMT == S_IFREG, info.st_nlink == 1, info.st_uid == getuid() else {
                throw CocoaError(.fileReadNoPermission)
            }
            device = info.st_dev
            inode = info.st_ino
            size = info.st_size
            seconds = info.st_mtimespec.tv_sec
            nanoseconds = info.st_mtimespec.tv_nsec
        }
    }

    package init(_ url: URL, create: Bool = false) throws {
        let folder = url.deletingLastPathComponent()
        if create {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true,
                                                    attributes: [.posixPermissions: 0o700])
        }
        name = url.lastPathComponent
        directory = open(folder.path, O_RDONLY | O_DIRECTORY | O_CLOEXEC | O_NOFOLLOW)
        guard directory >= 0 else { throw Self.error() }
    }

    deinit { close(directory) }

    private static func error() -> POSIXError { POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }

    private func identity(_ fd: Int32) throws -> Identity {
        var info = stat()
        guard fstat(fd, &info) == 0 else { throw Self.error() }
        return try Identity(info)
    }

    private func matches(_ path: String, _ fd: Int32) -> Bool {
        var entry = stat(), opened = stat()
        return fstatat(directory, path, &entry, AT_SYMLINK_NOFOLLOW) == 0 && fstat(fd, &opened) == 0
            && entry.st_dev == opened.st_dev && entry.st_ino == opened.st_ino && opened.st_nlink == 1
    }

    private func unchanged() throws {
        var info = stat()
        if fstatat(directory, name, &info, AT_SYMLINK_NOFOLLOW) == 0 {
            guard try Identity(info) == observed else { throw CocoaError(.fileWriteFileExists) }
        } else if errno != ENOENT || observed != nil {
            throw Self.error()
        }
    }

    package func locked<T>(timeout: TimeInterval = 0, _ body: () throws -> T) throws -> T {
        let fd = openat(directory, name + ".lock", O_RDWR | O_CREAT | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC, mode_t(0o600))
        guard fd >= 0 else { throw Self.error() }
        defer { close(fd) }
        _ = try identity(fd)
        guard fchmod(fd, 0o600) == 0 else { throw Self.error() }
        let deadline = ProcessInfo.processInfo.systemUptime + timeout
        while flock(fd, LOCK_EX | LOCK_NB) != 0 {
            guard errno == EWOULDBLOCK, ProcessInfo.processInfo.systemUptime < deadline else { throw Self.error() }
            usleep(10_000)
        }
        guard matches(name + ".lock", fd) else { throw CocoaError(.fileWriteFileExists) }
        return try body()
    }

    package func read(limit: Int = .max, tightenPermissions: Bool = false) throws -> Data? {
        let fd = openat(directory, name, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
        guard fd >= 0 else {
            if errno == ENOENT { observed = nil; return nil }
            throw Self.error()
        }
        let file = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        defer { try? file.close() }
        let version = try identity(fd)
        guard version.size <= limit else { throw CocoaError(.fileReadTooLarge) }
        if tightenPermissions, fchmod(fd, 0o600) != 0 { throw Self.error() }
        let data = try file.read(upToCount: Int(version.size)) ?? Data()
        guard data.count == version.size, try identity(fd) == version else { throw CocoaError(.fileReadUnknown) }
        observed = version
        return data
    }

    package func publish(_ data: Data) throws {
        let stage = ".studio-" + UUID().uuidString
        let fd = openat(directory, stage, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, mode_t(0o600))
        guard fd >= 0 else { throw Self.error() }
        let file = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        var staged = true
        defer {
            if staged && matches(stage, fd) { _ = unlinkat(directory, stage, 0) }
            try? file.close()
        }
        try file.write(contentsOf: data)
        try file.synchronize()
        guard matches(stage, fd) else { throw CocoaError(.fileWriteFileExists) }
        try unchanged()
        let flags = observed == nil ? UInt32(RENAME_EXCL) : 0
        guard renameatx_np(directory, stage, directory, name, flags) == 0 else { throw Self.error() }
        staged = false
    }

    /// Never recurse through an unexpected directory or follow a symbolic link.
    package func remove() throws {
        guard observed != nil else { return }
        try unchanged()
        guard unlinkat(directory, name, 0) == 0 else { throw Self.error() }
        observed = nil
    }

    package func preserve(as backup: URL) throws {
        guard observed != nil else { return }
        var currentDir = stat(), backupDir = stat()
        guard fstat(directory, &currentDir) == 0,
              lstat(backup.deletingLastPathComponent().path, &backupDir) == 0,
              currentDir.st_dev == backupDir.st_dev,
              currentDir.st_ino == backupDir.st_ino else {
            throw POSIXError(.EXDEV)
        }
        let stem = backup.deletingPathExtension().lastPathComponent
        let ext = backup.pathExtension.isEmpty ? "" : "." + backup.pathExtension
        var number = 1
        while true {
            let suffix = number <= 32 ? String(number) : UUID().uuidString
            let target = number == 1 ? backup.lastPathComponent : "\(stem) \(suffix)\(ext)"
            try unchanged()
            if renameatx_np(directory, name, directory, target, UInt32(RENAME_EXCL)) == 0 {
                observed = nil
                return
            }
            guard errno == EEXIST else { throw Self.error() }
            number += 1
        }
    }
}
