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

    /// An open directory can move. Choose each recovery name by attempting
    /// an exclusive rename inside it, without consulting the old folder path.
    package static func keepDisplaced(_ staging: URL, at final: URL, directory: Int32?) -> String {
        if let directory {
            var number = 1
            while true {
                let kept = name(final, number: number, previous: true)
                if renameatx_np(directory, staging.lastPathComponent, directory, kept, UInt32(RENAME_EXCL)) == 0 {
                    return "“\(final.lastPathComponent)” changed while saving. Review it and the copy kept as “\(kept)”."
                }
                guard errno == EEXIST else { break }
                number += 1
            }
        }
        return "The destination changed during recovery. Reconnect the original folder. "
            + "Review “\(final.lastPathComponent)” and the hidden file “\(staging.lastPathComponent)” there."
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
