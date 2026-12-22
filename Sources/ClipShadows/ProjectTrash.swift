import Foundation
import StudioKit

/// Files on their way to the Trash, with their total size.
struct LibraryFiles: Equatable, Sendable {
    var urls: [URL] = []
    var bytes: Int64 = 0
    var size: String { ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file) }
    var title: String { urls.count == 1 ? "1 file" : "\(urls.count.formatted()) files" }

    init(_ urls: [URL] = []) {
        for url in urls {
            self.urls.append(url)
            bytes += Int64((try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0)
        }
    }

    init(moved urls: [URL], bytes: Int64) {
        self.urls = urls
        self.bytes = bytes
    }
}

/// Moves one file to the Trash and returns its new place. Tests pass their own folder.
struct TrashCan: Sendable {
    var move: @Sendable (URL) throws -> URL?

    static let system = TrashCan { url in
        var place: NSURL?
        try FileManager.default.trashItem(at: url, resultingItemURL: &place)
        return place as URL?
    }
}

extension ProjectLibrary {
    /// A project and its previous save. Only the library's own project files qualify.
    func files(of project: URL) throws -> LibraryFiles {
        guard try list().contains(where: { $0.url.standardizedFileURL == project.standardizedFileURL }) else {
            throw EditorError("This project is no longer in the library. Open Projects again to refresh the list.")
        }
        return LibraryFiles([project, backupURL(project)].filter { FileManager.default.fileExists(atPath: $0.path) })
    }

    /// Both files go together, each named after the project so it can be recognized in the Trash.
    /// If either can’t be moved, both get their own names back. `adoptReturned` undoes the name
    /// after Put Back, or after a crash here.
    func trash(_ project: URL, to can: TrashCan) throws {
        // The previous save goes first. The project is what the list shows, so it leaves last.
        let found = try files(of: project).urls.reversed()
        let entry = try list().first { $0.url.standardizedFileURL == project.standardizedFileURL }
        let label = ProjectLocation.filename(entry?.name ?? "") + " "
        do {
            try Self.naming.withLock {
                var places: [(now: URL, home: URL)] = []
                do {
                    for home in found {
                        let named = home.deletingLastPathComponent().appending(path: label + home.lastPathComponent)
                        try ExclusiveRename.publish(from: home, to: named)
                        places.append((named, home))
                    }
                    for index in places.indices { places[index].now = try can.move(places[index].now) ?? places[index].now }
                } catch {
                    for place in places { try? FileManager.default.moveItem(at: place.now, to: place.home) }
                    throw error
                }
            }
        } catch {
            throw EditorError("The project couldn’t be moved to the Trash. Check access to the library, then try again. \(error.localizedDescription)")
        }
        forgetCurrent(project)
    }

    /// Finder puts a file back under its name in the Trash, “Birthday <id>.json”. Return it to the
    /// library’s own name. An existing file is never replaced.
    func adoptReturned() {
        Self.naming.withLock {
            for (folder, isOwn) in [(projects, Self.isProjectFile), (directory, Self.isLegacyFile)] {
                for name in (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? [] {
                    guard let space = name.lastIndex(of: " ") else { continue }
                    let own = String(name[name.index(after: space)...])
                    if isOwn(own) { try? ExclusiveRename.publish(from: folder.appending(path: name), to: folder.appending(path: own)) }
                }
            }
        }
    }

    /// Imported copies that no project, previous save or unfinished import needs. `keeping` adds
    /// names the open project’s Undo may bring back. Files the app did not name are never listed.
    func unusedMedia(keeping: Set<String> = []) throws -> LibraryFiles {
        let used: Set<String>
        do { used = try referencedMedia().union(try staging.publishingNames()).union(keeping) } catch {
            throw EditorError("Unused media was kept because a project or previous save can’t be read. Recover that project or move it to the Trash, then try again.")
        }
        let keys: [URLResourceKey] = [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey]
        return LibraryFiles(try FileManager.default.contentsOfDirectory(at: media, includingPropertiesForKeys: keys).filter { url in
            let name = url.lastPathComponent
            guard UUID(uuidString: String(name.prefix(36))) != nil, name.count == 36 || name.dropFirst(36).first == ".",
                  !used.contains(name.lowercased()), let info = try? url.resourceValues(forKeys: Set(keys)) else { return false }
            return info.isRegularFile == true && info.isSymbolicLink != true
        }.sorted { $0.path < $1.path })
    }

    /// Moves only files that were offered and are still unused now.
    func trashUnusedMedia(_ offered: LibraryFiles, keeping: Set<String>, to can: TrashCan) throws -> LibraryFiles {
        let names = Set(offered.urls.map(\.lastPathComponent))
        let ready = try unusedMedia(keeping: keeping).urls.filter { names.contains($0.lastPathComponent) }
        let bytes = LibraryFiles(ready).bytes
        for (index, url) in ready.enumerated() {
            do { _ = try can.move(url) } catch {
                let done = index == 0 ? "Unused media couldn’t be moved to the Trash." : "Moved \(index) of \(ready.count) files to the Trash."
                throw EditorError("\(done) Check access to the library, then try again. \(error.localizedDescription)")
            }
        }
        return LibraryFiles(moved: ready, bytes: bytes)
    }

    /// Everything in the library folder, as it appears in Finder.
    func size() -> Int64 {
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .fileSizeKey]
        guard let files = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: Array(keys)) else { return 0 }
        var total: Int64 = 0
        for case let url as URL in files {
            guard !Task.isCancelled else { break }
            if let info = try? url.resourceValues(forKeys: keys), info.isRegularFile == true { total += Int64(info.fileSize ?? 0) }
        }
        return total
    }
}

extension StagingLedger {
    /// Media that a running or interrupted import has not saved in a project yet.
    func publishingNames() throws -> Set<String> {
        guard FileManager.default.fileExists(atPath: directory.path) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        var names = Set<String>()
        for record in try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        where record.pathExtension == "json" {
            let data: Data
            do { data = try Data(contentsOf: record) } catch CocoaError.fileReadNoSuchFile { continue }
            let entry = try decoder.decode(Entry.self, from: data)
            names.formUnion((entry.publishing ?? []).map { $0.name.lowercased() })
        }
        return names
    }
}

extension EditorStore {
    func isOpen(_ url: URL) -> Bool { revision?.url.standardizedFileURL == url.standardizedFileURL }

    /// Moves a closed project to the Trash. Its media stays until `trashUnusedMedia`.
    func trashProject(_ url: URL) async throws {
        guard !isOpen(url) else { throw EditorError("This project is open. Open another project first.") }
        let can = trashCan
        try await clean { try $0.trash(url, to: can) }
    }

    func unusedMedia() async throws -> LibraryFiles {
        guard flush() else { throw EditorError("Save the open project first, then try again.") }
        let kept = undoMedia
        return try await clean { try $0.unusedMedia(keeping: kept) }
    }

    func trashUnusedMedia(_ offered: LibraryFiles) async throws {
        guard flush() else { throw EditorError("Save the open project first, then try again.") }
        let kept = undoMedia
        let can = trashCan
        let moved = try await clean { try $0.trashUnusedMedia(offered, keeping: kept, to: can) }
        statusBanner = moved.urls.isEmpty ? "Nothing was moved. This media is in use again." : "Moved \(moved.title) to the Trash"
        announcer.announce(statusBanner ?? "")
    }

    /// No import, tool or export starts while library files move.
    private func clean<Value: Sendable>(_ work: @escaping @Sendable (ProjectLibrary) throws -> Value) async throws -> Value {
        guard !busy else { throw EditorError("Finish the current task, then try again.") }
        guard let library else { throw EditorError("The library is unavailable. Check its location, then try again.") }
        isProcessingTool = true
        toolStatus = "Checking library files…"
        defer { isProcessingTool = false; toolStatus = "" }
        return try await Task.detached(priority: .userInitiated) { try work(library) }.value
    }
}
