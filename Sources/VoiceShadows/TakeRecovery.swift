import Foundation
import StudioKit

/// Marks a take as being recorded. The system drops the lock when the process ends for any
/// reason, so a file that can be locked has no recorder.
final class TakeLock: Sendable {
    private let descriptor: Int32

    /// Fails when the file can't be opened or another recorder holds it. A drive without locks
    /// still opens; recovery then relies on the file having stopped growing.
    init?(_ url: URL) {
        descriptor = open(url.path, O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK)
        guard descriptor >= 0 else { return nil }
        if flock(descriptor, LOCK_EX | LOCK_NB) != 0, errno == EWOULDBLOCK { return nil }
    }

    deinit { if descriptor >= 0 { close(descriptor) } }
}

/// The words being read, kept with the file until the take is listed. A lost take gets them back.
struct TakePassage: Codable, Equatable, Sendable {
    let title: String
    let text: String

    static let attribute = "shadowstudio.passage"

    /// Best effort. A drive that can't hold it only costs the transcript of a recovered take.
    func write(to url: URL) {
        guard let data = try? JSONEncoder().encode(self) else { return }
        _ = data.withUnsafeBytes { setxattr(url.path, Self.attribute, $0.baseAddress, $0.count, 0, XATTR_NOFOLLOW) }
    }

    init(title: String, text: String) {
        self.title = title
        self.text = text
    }

    init?(of url: URL) {
        let size = getxattr(url.path, Self.attribute, nil, 0, 0, XATTR_NOFOLLOW)
        guard size > 0 else { return nil }
        var data = Data(count: size)
        let read = data.withUnsafeMutableBytes { getxattr(url.path, Self.attribute, $0.baseAddress, $0.count, 0, XATTR_NOFOLLOW) }
        guard read == size, let passage = try? JSONDecoder().decode(Self.self, from: data) else { return nil }
        self = passage
    }

    static func remove(from url: URL) { _ = removexattr(url.path, attribute, XATTR_NOFOLLOW) }
}

/// Finds recordings that never reached the library, for example after a crash or force quit.
///
/// The recorder writes the WAV sizes only when it closes the file. Until then nearly all the
/// audio is on disk behind a header that says there is none. Recovery reads the original,
/// never changes it, and completes the sizes in a copy.
enum TakeRecovery {
    struct Take: Sendable {
        let original: String
        let filename: String
        let analysis: AudioAnalysis
        let recordedAt: Date
        let passage: TakePassage?
    }

    static let prefix = "recovered-"

    static func isTake(_ name: String) -> Bool {
        name.hasPrefix("take-") && name.hasSuffix(".wav") &&
            UUID(uuidString: String(name.dropFirst(5).dropLast(4))) != nil
    }

    static func recoveredName(for take: String) -> String { prefix + take.dropFirst(5) }

    /// A take another copy just finished is about to be listed by that copy.
    private static let listingTime: TimeInterval = 60
    /// A live take is written several times a second.
    private static let quietTime: TimeInterval = 10

    /// Copies every unlisted take in `folder`. Damaged, empty and busy files are skipped.
    static func recover(in folder: URL, listed: Set<String>, now: Date = Date()) async -> [Take] {
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: folder.path) else { return [] }
        struct Candidate { let url: URL; let version: SaveVersion; let recent: Bool }
        var candidates: [Candidate] = []
        for name in names.sorted() where isTake(name) && !listed.contains(name) && !listed.contains(recoveredName(for: name)) {
            let url = folder.appendingPathComponent(name)
            guard TakeLock(url) != nil, let version = try? SaveVersion(at: url),
                  let layout = try? WAVLayout(url), layout.audioBytes > 0,
                  let modified = try? FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate] as? Date
            else { continue }
            let age = now.timeIntervalSince(modified)
            if layout.finished && (0..<listingTime).contains(age) { continue }
            candidates.append(Candidate(url: url, version: version, recent: age < quietTime))
        }
        // An older copy of the app records without a lock. Its file keeps growing.
        if candidates.contains(where: \.recent) {
            do { try await Task.sleep(for: .milliseconds(1500)) } catch { return [] }
        }
        return candidates.compactMap { try? copy($0.url, version: $0.version) }
    }

    private static func copy(_ take: URL, version: SaveVersion) throws -> Take? {
        // Held to the end so two copies of the app can't recover the same take at once.
        guard let lock = TakeLock(take) else { return nil }
        defer { withExtendedLifetime(lock) {} }
        guard try SaveVersion(at: take) == version else { return nil }
        let fm = FileManager.default
        let folder = take.deletingLastPathComponent()
        let name = recoveredName(for: take.lastPathComponent)
        let destination = folder.appendingPathComponent(name)
        let recordedAt = try fm.attributesOfItem(atPath: take.path)[.creationDate] as? Date ?? Date()
        let passage = TakePassage(of: take)
        // An earlier recovery may have stopped before the library was saved.
        if try SaveVersion(at: destination) != nil {
            return Take(original: take.lastPathComponent, filename: name,
                        analysis: try WorkspaceStore.analyzeWAV(at: destination), recordedAt: recordedAt, passage: passage)
        }
        // The name is one that the stale-file cleanup recognizes if this is interrupted.
        let stage = folder.appendingPathComponent(".vs-import-\(UUID()).wav")
        let directory = try SaveDirectory(containing: stage)
        defer { directory.discard(stage) }
        try fm.copyItem(at: take, to: stage)
        guard try SaveVersion(at: take) == version else { return nil }
        try WAVLayout(stage).complete(stage)
        TakePassage.remove(from: stage)
        let analysis = try WorkspaceStore.analyzeWAV(at: stage)
        guard analysis.duration > 0 else { return nil }
        try directory.publish(stage, to: destination)
        return Take(original: take.lastPathComponent, filename: name, analysis: analysis, recordedAt: recordedAt, passage: passage)
    }
}

/// Where the audio starts in a RIFF WAV and how much of it is on disk, whatever its sizes say.
struct WAVLayout {
    private let audioStart: UInt64
    /// Whole frames only.
    let audioBytes: UInt64
    /// The container's own length matches the file.
    let finished: Bool

    init(_ url: URL) throws {
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        let length = try file.seekToEnd()
        func read(_ count: Int, at offset: UInt64) throws -> [UInt8] {
            try file.seek(toOffset: offset)
            guard let data = try file.read(upToCount: count), data.count == count else {
                throw CocoaError(.fileReadCorruptFile)
            }
            return [UInt8](data)
        }
        func number(_ bytes: ArraySlice<UInt8>) -> UInt64 {
            bytes.reversed().reduce(0) { $0 << 8 | UInt64($1) }
        }
        let header = try read(12, at: 0)
        guard header[0..<4].elementsEqual("RIFF".utf8), header[8..<12].elementsEqual("WAVE".utf8) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        var offset: UInt64 = 12
        var frameBytes: UInt64 = 0
        // The recorder writes four chunks. Stop early on a file that only looks like a WAV.
        for _ in 0..<32 {
            let chunk = try read(8, at: offset)
            let size = number(chunk[4..<8])
            offset += 8
            if chunk[0..<4].elementsEqual("data".utf8) {
                guard frameBytes > 0 else { break }
                finished = size > 0 && number(header[4..<8]) + 8 == length && offset + size <= length
                let limit = UInt64(UInt32.max) - offset
                let bytes = finished ? size : min(length - offset, limit)
                audioStart = offset
                audioBytes = bytes / frameBytes * frameBytes
                return
            }
            guard size <= length - offset else { throw CocoaError(.fileReadCorruptFile) }
            if chunk[0..<4].elementsEqual("fmt ".utf8) {
                guard size >= 16 else { throw CocoaError(.fileReadCorruptFile) }
                frameBytes = number(try read(16, at: offset)[12..<14])
                guard frameBytes > 0 else { throw CocoaError(.fileReadCorruptFile) }
            }
            offset += size + size % 2
        }
        throw CocoaError(.fileReadCorruptFile)
    }

    /// Writes the sizes the recorder would have written on close. Also freshens the date of a
    /// staged copy, so cleanup doesn't take it for an old one.
    func complete(_ url: URL) throws {
        let file = try FileHandle(forWritingTo: url)
        defer { try? file.close() }
        func write(_ value: UInt64, at offset: UInt64) throws {
            try file.seek(toOffset: offset)
            try file.write(contentsOf: withUnsafeBytes(of: UInt32(value).littleEndian) { Data($0) })
        }
        if !finished {
            let end = audioStart + audioBytes + audioBytes % 2
            try file.truncate(atOffset: end)
            try write(end - 8, at: 4)
        }
        try write(audioBytes, at: audioStart - 4)
        try file.synchronize()
    }
}
