import Foundation

/// A local, editable transfer. The manifest contains no path to the source library.
/// Media are copied once per referenced asset, including the handles outside each cut.
enum ProjectPackage {
    static let fileExtension = "clipshadows"
    static let typeIdentifier = "com.shadowfetch.clipshadows.project"

    private static func check(_ url: URL, directory: Bool = false) throws {
        let info = try url.resourceValues(forKeys: [.isSymbolicLinkKey, .isDirectoryKey, .isRegularFileKey])
        guard info.isSymbolicLink == false, directory ? info.isDirectory == true : info.isRegularFile == true else {
            throw EditorError("This project package is incomplete or contains a link. Save the package again from the original project.")
        }
    }

    static func write(_ project: ClipProject, from library: ProjectLibrary, to url: URL) async throws {
        try Task.checkCancellation()
        let fm = FileManager.default
        guard url.isFileURL, url.pathExtension.lowercased() == fileExtension, !fm.fileExists(atPath: url.path) else {
            throw EditorError("Choose a new name for the project package.")
        }
        var copy = project
        let used = Set(copy.clips.map(\.mediaId))
        copy.mediaPool.removeAll { !used.contains($0.id) }
        try library.validate(copy)
        let staging = url.deletingLastPathComponent().appending(path: ".package-\(UUID())", directoryHint: .isDirectory)
        let cleanup = StagingLedger.cleanupAction(for: staging, ledger: library.staging)
        defer { cleanup() }
        try fm.createDirectory(at: staging, withIntermediateDirectories: false)
        let media = staging.appending(path: "Media", directoryHint: .isDirectory)
        try fm.createDirectory(at: media, withIntermediateDirectories: false)
        for index in copy.mediaPool.indices {
            try Task.checkCancellation()
            let asset = copy.mediaPool[index]
            guard let file = ProjectLocation.mediaURL(asset.relativePath, in: library.media),
                  fm.isReadableFile(atPath: file.path) else {
                throw EditorError("“\(asset.name)” is offline. Relink it before saving a package.")
            }
            try check(file)
            let ext = file.pathExtension
            let name = asset.id.uuidString + (ext.isEmpty ? "" : ".\(ext)")
            try fm.copyItem(at: file, to: media.appendingPathComponent(name))
            copy.mediaPool[index].relativePath = name
        }
        let manifest = try ProjectLibrary.encoded(copy)
        try manifest.write(to: staging.appending(path: "project.json"), options: .withoutOverwriting)
        try Task.checkCancellation()
        try fm.moveItem(at: staging, to: url)
    }

    /// Check the manifest and re-inspect the actual media. The project becomes visible
    /// only after all new files have arrived. Never modify anything inside the package.
    static func read(_ url: URL, into library: ProjectLibrary) async throws -> ProjectLibrary.Revision {
        try Task.checkCancellation()
        guard url.isFileURL, url.pathExtension.lowercased() == fileExtension else {
            throw EditorError("Choose a Shadow Studio project package.")
        }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let manifest = url.appending(path: "project.json")
        let source = url.appending(path: "Media", directoryHint: .isDirectory)
        try check(url, directory: true)
        try check(manifest)
        try check(source, directory: true)
        var project: ClipProject
        do {
            project = try library.open(manifest).project
        } catch let error as EditorError where error == .newerProject {
            throw error
        } catch {
            throw EditorError("This project package is damaged. Save the package again from the original project.")
        }
        project.id = UUID()
        project.updatedAt = .now
        let batch = try ImportBatch(library)
        defer { batch.finish() }
        let required = Dictionary(grouping: project.clips, by: \.mediaId).mapValues { $0.map(\.sourceEnd).max() ?? 0 }
        project.mediaPool.removeAll { required[$0.id] == nil }
        for index in project.mediaPool.indices {
            try Task.checkCancellation()
            let asset = project.mediaPool[index]
            guard let file = ProjectLocation.mediaURL(asset.relativePath, in: source) else {
                throw EditorError("This project package is damaged. Save the package again from the original project.")
            }
            try check(file)
            var imported = try await MediaImporter.copy(file, into: batch.directory, replacing: asset,
                                                         requiredDuration: required[asset.id] ?? 0)
            imported.name = asset.name
            imported.addedAt = asset.addedAt
            project.mediaPool[index] = imported
        }
        let installed = try batch.publish(project.mediaPool)
        do {
            try Task.checkCancellation()
            return try library.create(project)
        } catch {
            for copy in installed { _ = try? copy.withdraw(from: library.media) }
            throw error
        }
    }
}
