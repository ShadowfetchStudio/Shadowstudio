import Darwin
import Foundation

public enum ExclusiveRename {
    /// Publish a complete regular file without replacing another writer's result.
    /// Keep directory migrations on renamex_np: a directory copy is not atomic.
    public static func publish(from source: URL, to destination: URL) throws {
        try publish(from: source, to: destination) { renamex_np($0, $1, UInt32(RENAME_EXCL)) }
    }

    static func publish(from source: URL, to destination: URL,
                        renameExcl: (String, String) -> Int32) throws {
        let src = source.path, dst = destination.path
        guard renameExcl(src, dst) != 0 else { return }
        let code = errno
        guard code == ENOTSUP || code == EOPNOTSUPP else {
            throw POSIXError(POSIXErrorCode(rawValue: code) ?? .EIO)
        }
        var info = stat()
        guard lstat(src, &info) == 0, info.st_mode & S_IFMT == S_IFREG else { throw POSIXError(.ENOTSUP) }
        guard link(src, dst) == 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        // The destination is committed. A leftover staging link is recoverable.
        _ = unlink(src)
    }
}
