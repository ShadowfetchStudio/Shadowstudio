import Foundation
import SQLite3

/// The format of Wire's databases, kept in SQLite's own `user_version`. Raise it when an older app
/// could damage or misread the new data. Libraries from before this record hold 0 and still open.
/// Resources/recovery.py has the same number.
enum LibraryVersion {
    static let current = 1
    static let files = ["stories.sqlite", "seen.sqlite", "source-health.sqlite"]
    static let advice = "This library was saved by a newer version of Shadow Studio. Update the app, then open Wire again. Nothing was changed."

    /// Reads without opening the file for writing, so a newer library stays exactly as it was.
    static func isNewer(_ file: URL) -> Bool {
        let size = (try? FileManager.default.attributesOfItem(atPath: file.path + "-wal"))?[.size] as? NSNumber
        guard let size, size.int64Value > 0 else { return header(file) > current }
        // The newest version may still be in the log.
        var handle: OpaquePointer?
        defer { if let handle { sqlite3_close(handle) } }
        guard sqlite3_open_v2(file.path, &handle, SQLITE_OPEN_READONLY, nil) == SQLITE_OK,
              let db = handle else { return header(file) > current }
        sqlite3_busy_timeout(db, 5000)
        var stmt: OpaquePointer?
        defer { sqlite3_finalize(stmt) }
        guard sqlite3_prepare_v2(db, "PRAGMA user_version", -1, &stmt, nil) == SQLITE_OK,
              sqlite3_step(stmt) == SQLITE_ROW else { return header(file) > current }
        return Int(sqlite3_column_int(stmt, 0)) > current
    }

    private static func header(_ file: URL) -> Int {
        guard let handle = try? FileHandle(forReadingFrom: file) else { return 0 }
        defer { try? handle.close() }
        guard let data = try? handle.read(upToCount: 64), data.count == 64,
              data.starts(with: Data("SQLite format 3\0".utf8)) else { return 0 }
        return Int(Int32(bitPattern: data.suffix(4).reduce(UInt32(0)) { $0 << 8 | UInt32($1) }))
    }
}
