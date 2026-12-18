import Foundation

/// Shared by movie, subtitle and recording saves. The final exchange and any
/// rollback stay relative to the directory that was open at the time of saving.
package enum FilePublication {
    package static func inheritMetadata(from original: URL, to staged: URL) throws {
        let flags = copyfile_flags_t(COPYFILE_ACL | COPYFILE_XATTR | COPYFILE_NOFOLLOW)
        guard copyfile(original.path, staged.path, nil, flags) == 0 else {
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }
        let attributes = try FileManager.default.attributesOfItem(atPath: original.path)
        let kept = attributes.filter { $0.key == .posixPermissions || $0.key == .creationDate }
        try FileManager.default.setAttributes(kept, ofItemAtPath: staged.path)
    }

    private static func name(_ url: URL, number: Int, previous: Bool = false) -> String {
        let ext = url.pathExtension.isEmpty ? "" : ".\(url.pathExtension)"
        let index = number == 1 ? "" : " \(number)"
        let suffix = (previous ? " (previous)" : "") + index + ext
        var stem = url.deletingPathExtension().lastPathComponent
        while !stem.isEmpty, stem.utf8.count + suffix.utf8.count > 255 { stem.removeLast() }
        if previous && (stem.isEmpty || stem.hasPrefix(".")) { stem = "Recovered" }
        return stem + suffix
    }

    /// lstat sees a dangling link as an occupied name. Publication must still
    /// be exclusive since another writer can win after this suggestion.
    package static func available(_ url: URL) -> URL {
        var result = url
        var number = 1
        var info = stat()
        while lstat(result.path, &info) == 0 {
            number += 1
            result = url.deletingLastPathComponent().appendingPathComponent(name(url, number: number))
        }
        return result
    }

    /// Restore only the unlinked output, never a file found at a reused path.
    /// A clone is constant-space. On a volume without clones, copy privately
    /// and expose the completed file under its old name only if still free.
    static func recover(_ source: Int32, in directory: Int32, as stage: URL, allowClone: Bool = true) -> String? {
        let name = stage.lastPathComponent
        if allowClone, fclonefileat(source, directory, name, UInt32(CLONE_ACL)) == 0 { return name }
        let occupied = allowClone && errno == EEXIST
        let ext = stage.pathExtension.isEmpty ? "" : ".\(stage.pathExtension)"
        let copy = "Recovered \(UUID())" + ext
        if occupied, fclonefileat(source, directory, copy, UInt32(CLONE_ACL)) == 0 { return copy }
        let fd = openat(directory, copy, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW, 0o600)
        guard fd >= 0 else { return nil }
        defer { close(fd) }
        let status = fcopyfile(source, fd, nil, copyfile_flags_t(COPYFILE_DATA))
        var held = stat(), visible = stat()
        guard fstat(fd, &held) == 0, fstatat(directory, copy, &visible, AT_SYMLINK_NOFOLLOW) == 0,
              held.st_dev == visible.st_dev, held.st_ino == visible.st_ino else { return nil }
        guard status == 0 else {
            _ = unlinkat(directory, copy, 0)
            return nil
        }
        return renameatx_np(directory, copy, directory, name, UInt32(RENAME_EXCL)) == 0 ? name : copy
    }

    /// An open directory can move. Choose each recovery name by attempting
    /// an exclusive rename inside it, without consulting the old folder path.
    fileprivate static func keepDisplaced(_ staging: URL, at final: URL, directory: Int32) -> String {
        var number = 1
        while true {
            let kept = name(final, number: number, previous: true)
            if renameatx_np(directory, staging.lastPathComponent, directory, kept, UInt32(RENAME_EXCL)) == 0 {
                return "“\(final.lastPathComponent)” changed while saving. Review it and the copy kept as “\(kept)”."
            }
            guard errno == EEXIST else { break }
            number += 1
        }
        return "The destination changed during recovery. Reconnect the original folder. "
            + "Review “\(final.lastPathComponent)” and the hidden file “\(staging.lastPathComponent)” there."
    }
}

/// Compare ctime too while validating an approved file. A rename or a
/// metadata transfer legitimately changes it, so omit it across the exchange.
package struct SaveVersion: Equatable, Sendable {
    private let device: dev_t
    private let inode: ino_t
    package let size: off_t
    private let modified: timespec
    private let changed: timespec

    package func isSameFile(as other: Self) -> Bool {
        device == other.device && inode == other.inode && size == other.size &&
            modified.tv_sec == other.modified.tv_sec && modified.tv_nsec == other.modified.tv_nsec
    }

    package static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.isSameFile(as: rhs) && lhs.changed.tv_sec == rhs.changed.tv_sec &&
            lhs.changed.tv_nsec == rhs.changed.tv_nsec
    }

    fileprivate init(_ info: stat) throws {
        guard info.st_mode & S_IFMT == S_IFREG else { throw POSIXError(.EINVAL) }
        device = info.st_dev
        inode = info.st_ino
        size = info.st_size
        modified = info.st_mtimespec
        changed = info.st_ctimespec
    }

    package init?(at file: URL, directory: Int32? = nil) throws {
        var info = stat()
        let path = directory == nil ? file.path : file.lastPathComponent
        guard fstatat(directory ?? AT_FDCWD, path, &info, AT_SYMLINK_NOFOLLOW) == 0 else {
            if errno == ENOENT || errno == ENOTDIR { return nil }
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }
        try self.init(info)
    }
}

/// Remember a directory across an encoder run without keeping a volume busy.
/// Reopen only for publication or cleanup. A different directory at the same
/// path must not receive the old directory's writes or deletes.
package struct SaveDirectory: Equatable, Sendable {
    private let device: dev_t
    private let inode: ino_t

    package struct Changed: LocalizedError {
        package init() {}
        package var errorDescription: String? {
            "The destination folder changed. Reconnect the original folder and check the files there."
        }
    }

    package init(containing file: URL) throws {
        var info = stat()
        guard stat(file.deletingLastPathComponent().path, &info) == 0,
              info.st_mode & S_IFMT == S_IFDIR else { throw Changed() }
        device = info.st_dev
        inode = info.st_ino
    }

    package func descriptor(containing file: URL) throws -> Int32 {
        let fd = open(file.deletingLastPathComponent().path, O_RDONLY | O_DIRECTORY | O_CLOEXEC)
        guard fd >= 0 else { throw Changed() }
        var info = stat()
        guard fstat(fd, &info) == 0, info.st_dev == device, info.st_ino == inode else {
            close(fd)
            throw Changed()
        }
        return fd
    }

    package func discard(_ file: URL) {
        guard let fd = try? descriptor(containing: file) else { return }
        defer { close(fd) }
        var info = stat()
        guard fstatat(fd, file.lastPathComponent, &info, AT_SYMLINK_NOFOLLOW) == 0,
              info.st_mode & S_IFMT == S_IFREG else { return }
        _ = unlinkat(fd, file.lastPathComponent, 0)
    }

    package func publish(_ stage: URL, to output: URL) throws {
        guard stage.deletingLastPathComponent().standardizedFileURL == output.deletingLastPathComponent().standardizedFileURL
        else { throw Changed() }
        let fd = try descriptor(containing: stage)
        defer { close(fd) }
        guard renameatx_np(fd, stage.lastPathComponent, fd, output.lastPathComponent, UInt32(RENAME_EXCL)) == 0 else {
            let code = errno
            if code == EEXIST { throw CocoaError(.fileWriteFileExists) }
            guard code == ENOTSUP || code == EINVAL else { throw POSIXError(POSIXErrorCode(rawValue: code) ?? .EIO) }
            guard try Self(containing: stage) == self else { throw Changed() }
            try FileManager.default.moveItem(at: stage, to: output)
            return
        }
    }
}

extension SaveDirectory {
    package struct Conflict: LocalizedError {
        package let detail: String
        package var errorDescription: String? { detail }
    }

    /// Keep the completed bytes open across the swap. An atomic save by
    /// another editor can unlink them before either name has been verified.
    /// The common path reads no media and creates no additional copy.
    package func replace(_ stage: URL, withVersion take: SaveVersion, at final: URL,
                         expecting original: SaveVersion, swap: ((URL, URL) -> Int32)? = nil,
                         beforeRestore: (() throws -> Void)? = nil) throws {
        guard stage.deletingLastPathComponent().standardizedFileURL == final.deletingLastPathComponent().standardizedFileURL
        else { throw Changed() }
        let directory = try descriptor(containing: stage)
        defer { close(directory) }
        let name = stage.lastPathComponent
        let held = openat(directory, name, O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK)
        guard held >= 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        defer { close(held) }
        var info = stat()
        guard fstat(held, &info) == 0, try SaveVersion(info).isSameFile(as: take) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        func matches(_ file: URL, _ version: SaveVersion) -> Bool {
            (try? SaveVersion(at: file, directory: directory))?.isSameFile(as: version) == true
        }
        func exchange() -> Int32 {
            renameatx_np(directory, name, directory, final.lastPathComponent, UInt32(RENAME_SWAP))
        }
        func conflict() -> Conflict {
            var detail = FilePublication.keepDisplaced(stage, at: final, directory: directory)
            // If another app moved our output it still has a name. Only
            // recover a take that was actually unlinked, never overwrite.
            if fstat(held, &info) == 0, info.st_nlink == 0 {
                if (try? SaveVersion(info))?.isSameFile(as: take) == true,
                   let recovered = FilePublication.recover(held, in: directory, as: stage) {
                    detail += " Recover the new file at “\(recovered)” in the original folder."
                } else {
                    detail += " The new file could not be recovered."
                }
            }
            return Conflict(detail: detail)
        }
        guard (swap?(stage, final) ?? exchange()) == 0 else {
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }
        guard (try? Self(containing: final)) == self, matches(final, take) else { throw conflict() }
        if matches(stage, original), unlinkat(directory, name, 0) == 0 { return }
        // We displaced a different file or could not retire the approved
        // one. Only put it back if a later save has not superseded ours.
        do { try beforeRestore?() } catch { throw conflict() }
        guard (try? Self(containing: final)) == self, matches(final, take),
              exchange() == 0, matches(stage, take) else { throw conflict() }
        throw CocoaError(.fileWriteFileExists)
    }
}
