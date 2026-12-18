import Darwin
import Foundation

/// One ticket owns all private copies until their project revision reaches disk.
/// The write-ahead record covers the gap between the first rename and that save.
struct ImportBatch: Sendable {
    let library: ProjectLibrary
    let ticket: StagingLedger.Ticket
    var directory: URL { ticket.item }

    init(_ library: ProjectLibrary) throws {
        self.library = library
        let stage = library.media.appending(path: ".import-\(UUID())", directoryHint: .isDirectory)
        guard let ticket = library.staging.register(stage) else {
            throw EditorError("Can’t record a safe import. Check the library permissions and available space.")
        }
        self.ticket = ticket
        do { try FileManager.default.createDirectory(at: stage, withIntermediateDirectories: false) }
        catch { library.staging.release(ticket); throw error }
    }

    func finish() { library.staging.finish(ticket) }

    struct Copy: Codable, Equatable {
        let name: String
        let device: dev_t
        let inode: ino_t
        let size: off_t
        let modified, nanos: Int

        init(_ file: URL) throws {
            var info = stat()
            guard lstat(file.path, &info) == 0, info.st_mode & S_IFMT == S_IFREG else {
                throw EditorError("The imported file is missing or has changed.")
            }
            name = file.lastPathComponent
            device = info.st_dev
            inode = info.st_ino
            size = info.st_size
            modified = info.st_mtimespec.tv_sec
            nanos = info.st_mtimespec.tv_nsec
        }

        /// Never delete other files just because they are absent from the current project.
        func withdraw(from media: URL) throws -> URL? {
            guard UUID(uuidString: String(name.prefix(36))) != nil,
                  name.count == 36 || name.dropFirst(36).first == ".",
                  !name.contains("/"), !name.contains("\0") else { return nil }
            let file = media.appendingPathComponent(name)
            guard (try? Self(file)) == self else { return nil }
            if unlink(file.path) == 0 { return file }
            if errno != ENOENT {
                throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
            }
            return nil
        }
    }

    /// No exposure of partially copied files, even on volumes without hard links.
    func publish(_ assets: [MediaAsset]) throws -> [Copy] {
        let copies = try assets.map { try Copy(directory.appendingPathComponent($0.relativePath)) }
        try library.staging.record(ticket, publishing: copies)
        var installed = 0
        do {
            for copy in copies {
                try Task.checkCancellation()
                let source = directory.appendingPathComponent(copy.name)
                let target = library.media.appendingPathComponent(copy.name)
                guard renamex_np(source.path, target.path, UInt32(RENAME_EXCL)) == 0 else {
                    throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
                }
                installed += 1
            }
            // Keep only the receipt during autosave. A partial rejected input, if any,
            // stays in the registered directory until finish() removes it.
            _ = rmdir(directory.path)
            return copies
        } catch {
            for copy in copies.prefix(installed) { _ = try? copy.withdraw(from: library.media) }
            throw error
        }
    }
}
