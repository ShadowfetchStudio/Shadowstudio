import StudioKit
import Darwin
import Foundation

struct EditorError: LocalizedError, Equatable {
    var errorDescription: String?
    /// The next step the error banner offers, if any.
    var recovery: ErrorRecovery?
    init(_ message: String, recovery: ErrorRecovery? = nil) {
        errorDescription = message
        self.recovery = recovery
    }

    /// Our own errors already say what to do. A system error keeps its words and gains a next step.
    static func explain(_ error: Error, next: String) -> String {
        error is EditorError ? error.localizedDescription : "\(sentence(error)) \(next)"
    }

    /// The system’s own words. AVFoundation leaves out the period.
    static func sentence(_ error: Error) -> String {
        let detail = error.localizedDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        return detail.last.map { ".!?".contains($0) } == true ? detail : detail + "."
    }

    /// The step that fits why the library’s disk refused. `then` finishes it, such as “choose Save”.
    static func libraryStep(_ error: Error, then: String, missing: String? = nil, other: String? = nil) -> String {
        if ExportFailure.isOutOfSpace(error) { return "Free up space on the library’s disk, then \(then)." }
        if ExportFailure.isReadOnly(error) { return "Make the library’s disk writable, then \(then)." }
        if ExportFailure.isNoPermission(error) { return "Allow changes to the library folder in Finder, then \(then)." }
        if ExportFailure.isMissing(error) { return missing ?? "Reconnect the library’s drive or put its folder back, then \(then)." }
        return other ?? "Check that the library’s drive is connected, then \(then)."
    }

    static let newerProject = EditorError("This project needs a newer version of Shadow Studio. Update the app, then open it again.")
}

/// Media are immutable shared copies. Revisions and project duplicates are small JSON files.
struct ProjectLibrary: Sendable {
    struct Revision {
        let project: ClipProject
        let url: URL
        fileprivate let bytes: Data
    }

    struct Entry: Identifiable, Equatable, Sendable {
        let url: URL
        let name: String
        let date: Date
        let duration: Double
        let isReadable: Bool
        let canRecover: Bool
        var needsRecovery: Bool { !isReadable && canRecover }
        var id: URL { url }
    }

    let directory: URL
    var media: URL { directory.appending(path: "media", directoryHint: .isDirectory) }
    var legacyURL: URL { directory.appending(path: "project.json") }
    var projects: URL { directory.appending(path: "Projects", directoryHint: .isDirectory) }
    private var currentPointer: URL { directory.appending(path: "current.txt") }
    private var fm: FileManager { .default }
    /// One thread at a time renames project files for the Trash or takes returned ones back.
    static let naming = NSLock()

    static func isProjectFile(_ name: String) -> Bool {
        let primary = name.hasSuffix(".previous") ? String(name.dropLast(9)) : name
        return primary.hasSuffix(".json") && UUID(uuidString: String(primary.dropLast(5))) != nil
    }

    static func isLegacyFile(_ name: String) -> Bool { name == "project.json" || name == "project.json.previous" }

    init(root: URL) throws {
        directory = root.appending(path: "ClipData", directoryHint: .isDirectory)
        try fm.createDirectory(at: projects, withIntermediateDirectories: true)
        try fm.createDirectory(at: media, withIntermediateDirectories: true)
    }

    static func encoded(_ project: ClipProject) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(project)
    }

    private static func damaged(_ problem: String) -> EditorError {
        EditorError(problem + " Open Projects and use Recover Copy if it is available.")
    }

    func validate(_ project: ClipProject) throws {
        guard project.formatVersion == ClipProject.currentVersion else { throw EditorError.newerProject }
        let limit = ClipProject.maximumDuration
        guard Set(project.mediaPool.map(\.id)).count == project.mediaPool.count,
              Set(project.clips.map(\.id)).count == project.clips.count,
              Set(project.captions.map(\.id)).count == project.captions.count,
              Set(project.markers.map(\.id)).count == project.markers.count else {
            throw Self.damaged("This project lists the same item twice.")
        }
        let assets = Dictionary(uniqueKeysWithValues: project.mediaPool.map { ($0.id, $0) })
        for asset in project.mediaPool {
            guard ProjectLocation.mediaURL(asset.relativePath, in: media) != nil,
                  asset.duration > 0, asset.duration <= limit else {
                throw Self.damaged("This project points to media in a way that isn’t valid.")
            }
        }
        for clip in project.clips {
            guard let asset = assets[clip.mediaId], clip.sourceStart >= 0,
                  // A stretched still can span the entire timeline at the maximum 4× source speed.
                  clip.sourceEnd > clip.sourceStart, clip.sourceEnd <= (asset.kind == .image ? limit * 4 : asset.duration + 0.001),
                  (0.25...4).contains(clip.speed), clip.timelineStart >= 0, clip.timelineEnd <= limit,
                  clip.transform.isValid, clip.endTransform?.isValid != false,
                  !clip.track.isVideo || asset.kind != .audio else {
                throw Self.damaged("A clip in this project has times that aren’t valid.")
            }
        }
        for lane in TrackKind.allCases {
            let clips = project.clips.filter { $0.track == lane }.sorted { $0.timelineStart < $1.timelineStart }
            for (left, right) in zip(clips, clips.dropFirst()) where left.timelineEnd > right.timelineStart + 0.0001 {
                throw Self.damaged("Two clips in this project overlap on the same track.")
            }
        }
        guard project.captions.allSatisfy({
            $0.startTime >= 0 && $0.endTime > $0.startTime && $0.endTime <= limit
                && (1...256).contains($0.fontSize) && (0...1).contains($0.yPosition)
        }), project.markers.allSatisfy({ (0...limit).contains($0.time) }) else {
            throw Self.damaged("A caption or marker in this project has a time or size that isn’t valid.")
        }
    }

    private func decode(_ data: Data) throws -> ClipProject {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let project = try decoder.decode(ClipProject.self, from: data)
        try validate(project)
        return project
    }

    private func projectURL(_ id: UUID) -> URL { projects.appending(path: id.uuidString + ".json") }

    func current() throws -> Revision? {
        adoptReturned()
        if fm.fileExists(atPath: currentPointer.path) {
            let key = try String(contentsOf: currentPointer, encoding: .utf8)
            if let id = UUID(uuidString: key) { return try open(projectURL(id)) }
        }
        if fm.fileExists(atPath: legacyURL.path) { return try open(legacyURL) }
        if let first = try list().first(where: { $0.isReadable }) { return try open(first.url) }
        return nil
    }

    func open(_ url: URL) throws -> Revision {
        let info = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
        guard info.isRegularFile == true, info.isSymbolicLink != true else {
            throw EditorError("This project is a link or folder, not a project file. Put the original file back in the library.")
        }
        let bytes = try Data(contentsOf: url)
        return Revision(project: try decode(bytes), url: url, bytes: bytes)
    }

    func activate(_ revision: Revision) throws {
        let key = revision.url == legacyURL ? "legacy" : revision.url.deletingPathExtension().lastPathComponent
        // The pointer is a launch hint. Never replace it just because a clip was edited.
        if (try? String(contentsOf: currentPointer, encoding: .utf8)) == key { return }
        try key.write(to: currentPointer, atomically: true, encoding: .utf8)
    }

    /// Launch must not look for a project that is in the Trash.
    func forgetCurrent(_ url: URL) {
        let key = url == legacyURL ? "legacy" : url.deletingPathExtension().lastPathComponent
        if (try? String(contentsOf: currentPointer, encoding: .utf8)) == key { try? fm.removeItem(at: currentPointer) }
    }

    func create(_ project: ClipProject) throws -> Revision {
        try validate(project)
        let bytes = try Self.encoded(project)
        let url = projectURL(project.id)
        // Publish only a complete file, and never over an existing one. A full disk used to leave
        // an empty project behind. A crash while writing leaves a hidden `<file>.sb-…` copy that
        // launch removes later, not a partial project.
        let staging = url.appendingPathExtension("sb-create-\(UUID().uuidString)")
        do {
            try bytes.write(to: staging, options: .withoutOverwriting)
            do { try ExclusiveRename.publish(from: staging, to: url) }
            catch let error as POSIXError {
                if error.code == .EEXIST { throw CocoaError(.fileWriteFileExists, userInfo: [NSFilePathErrorKey: url.path]) }
                throw CocoaError(.fileWriteUnknown, userInfo: [NSFilePathErrorKey: url.path,
                                                               NSUnderlyingErrorKey: error])
            }
        } catch {
            try? fm.removeItem(at: staging)
            throw error
        }
        return Revision(project: project, url: url, bytes: bytes)
    }

    /// Only needed on recovery of a dead writer. Count duplicates, legacy projects
    /// and previous saves, including ones the user has never opened in this session.
    func referencedMedia() throws -> Set<String> {
        adoptReturned()
        var files = try fm.contentsOfDirectory(at: projects, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "json" || $0.lastPathComponent.hasSuffix(".json.previous") }
        for file in try fm.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        where Self.isLegacyFile(String(file.lastPathComponent.split(separator: " ").last ?? "")) { files.append(file) }
        var used = Set<String>()
        for file in files {
            for asset in try open(file).project.mediaPool { used.insert(asset.relativePath.lowercased()) }
        }
        return used
    }

    func backupURL(_ url: URL) -> URL { url.appendingPathExtension("previous") }

    func backup(of revision: Revision) throws -> ClipProject {
        try open(backupURL(revision.url)).project
    }

    func save(_ project: ClipProject, replacing revision: Revision) throws -> Revision {
        try validate(project)
        let bytes = try Self.encoded(project)
        // Cooperating writers lock the current inode before comparing the URL's bytes.
        // Encode first to minimize lock time. Atomic replacement publishes a new inode
        // only after the recovery copy has been written.
        let fd = Darwin.open(revision.url.path, O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_EXLOCK | O_NONBLOCK)
        guard fd >= 0 else {
            let code = errno
            if code == EWOULDBLOCK {
                throw EditorError("Another editor is saving this project. Retry or save a separate copy.")
            }
            throw POSIXError(POSIXErrorCode(rawValue: code) ?? .EIO)
        }
        defer { close(fd) }
        var opened = stat(), entry = stat()
        guard fstat(fd, &opened) == 0, opened.st_mode & S_IFMT == S_IFREG,
              lstat(revision.url.path, &entry) == 0,
              entry.st_dev == opened.st_dev, entry.st_ino == opened.st_ino else {
            throw EditorError("This project is a link or folder, not a project file. Put the original file back in the library.")
        }
        let currentBytes = try FileHandle(fileDescriptor: fd, closeOnDealloc: false).readToEnd() ?? Data()
        guard project.id == revision.project.id, currentBytes == revision.bytes else {
            throw EditorError("The project changed on disk. Save a copy to keep both versions.")
        }
        if bytes != revision.bytes {
            let backup = backupURL(revision.url)
            var backupInfo = stat()
            if lstat(backup.path, &backupInfo) == 0 {
                guard backupInfo.st_mode & S_IFMT == S_IFREG else {
                    throw EditorError("The previous save is a link or folder, not a project file. Put the original file back in the library.")
                }
            } else if errno != ENOENT {
                throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
            }
            try revision.bytes.write(to: backup, options: .atomic)
            try bytes.write(to: revision.url, options: .atomic)
        }
        return Revision(project: project, url: revision.url, bytes: bytes)
    }

    /// An atomic save writes a hidden temporary copy beside the file and renames it into place.
    /// A crash between the two leaves `<file>.sb-…` behind. Remove those once they are `age`
    /// old, so a save still running in another editor is never touched. Only temporary copies
    /// of project files and the launch pointer qualify.
    func removeInterruptedSaves(now: Date = .now, age: TimeInterval = 3_600) -> [URL] {
        var removed: [URL] = []
        for (folder, owned) in [(projects, Self.isProjectFile), (directory, { Self.isLegacyFile($0) || $0 == "current.txt" })] {
            for name in (try? fm.contentsOfDirectory(atPath: folder.path)) ?? [] {
                guard let marker = name.range(of: ".sb-"), owned(String(name[..<marker.lowerBound])) else { continue }
                let url = folder.appending(path: name, directoryHint: .notDirectory)
                guard let info = try? url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey,
                                                                   .contentModificationDateKey]),
                      info.isRegularFile == true, info.isSymbolicLink != true,
                      let modified = info.contentModificationDate, now.timeIntervalSince(modified) >= age,
                      (try? fm.removeItem(at: url)) != nil else { continue }
                removed.append(url)
            }
        }
        return removed
    }

    func recoveryProject(for url: URL) throws -> ClipProject {
        let recovered = try open(backupURL(url)).project
        guard url == legacyURL || UUID(uuidString: url.deletingPathExtension().lastPathComponent) == recovered.id else {
            throw EditorError("This previous save belongs to a different project. Open another project or restore the library from a backup.")
        }
        return recovered
    }

    func list() throws -> [Entry] {
        adoptReturned()
        let filenames = try fm.contentsOfDirectory(atPath: projects.path)
        var urls = Set<URL>()
        for filename in filenames {
            let url = projects.appending(path: filename, directoryHint: .notDirectory)
            let primary = url.pathExtension == "previous" ? url.deletingPathExtension() : url
            if primary.pathExtension == "json", UUID(uuidString: primary.deletingPathExtension().lastPathComponent) != nil {
                urls.insert(primary)
            }
        }
        if fm.fileExists(atPath: legacyURL.path) || fm.fileExists(atPath: backupURL(legacyURL).path) {
            urls.insert(legacyURL)
        }
        return try urls.map { url in
            try Task.checkCancellation()
            let current = try? open(url).project
            let previous = fm.fileExists(atPath: backupURL(url).path) ? try? recoveryProject(for: url) : nil
            let display = current ?? previous
            return Entry(url: url, name: display?.name ?? "Unreadable project",
                         date: display?.updatedAt ?? .distantPast, duration: display?.totalDuration ?? 0,
                         isReadable: current != nil, canRecover: previous != nil)
        }.sorted { $0.date == $1.date ? $0.url.path < $1.url.path : $0.date > $1.date }
    }

}

private extension ClipTransform {
    var isValid: Bool {
        (0.05...10).contains(scale) && abs(panX) <= 2 && abs(panY) <= 2
            && abs(rotationDegrees) <= 360 && (0...1).contains(opacity)
    }
}
