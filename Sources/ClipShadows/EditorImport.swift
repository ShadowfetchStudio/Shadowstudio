import AppKit
import AVFoundation
import ImageIO
import UniformTypeIdentifiers

enum MediaImporter {
    /// Preserve fast same-volume clones. If a byte copy is necessary, the synchronous
    /// progress callback runs on the importing task so Quit can stop a large transfer.
    static func copyFile(_ source: URL, to target: URL) throws {
        try Task.checkCancellation()
        guard let state = copyfile_state_alloc() else { throw POSIXError(.ENOMEM) }
        defer { copyfile_state_free(state) }
        let progress: copyfile_callback_t = { _, phase, _, _, _, _ in
            Task.isCancelled || phase == COPYFILE_ERR ? COPYFILE_QUIT : COPYFILE_CONTINUE
        }
        guard copyfile_state_set(state, UInt32(COPYFILE_STATE_STATUS_CB),
                                 unsafeBitCast(progress, to: UnsafeRawPointer.self)) == 0 else {
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }
        let flags = copyfile_flags_t(COPYFILE_ALL | COPYFILE_CLONE | COPYFILE_EXCL | COPYFILE_NOFOLLOW)
        guard copyfile(source.path, target.path, state, flags) == 0 else {
            let code = errno
            try Task.checkCancellation()
            throw POSIXError(POSIXErrorCode(rawValue: code) ?? .EIO)
        }
    }

    static func copy(_ source: URL, into directory: URL, replacing old: MediaAsset? = nil,
                     requiredDuration: Double = 0) async throws -> MediaAsset {
        try Task.checkCancellation()
        let access = source.startAccessingSecurityScopedResource()
        defer { if access { source.stopAccessingSecurityScopedResource() } }
        let url = source.resolvingSymlinksInPath()
        guard url.isFileURL, try url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else {
            throw EditorError("Select a media file.")
        }
        let name = source.deletingPathExtension().lastPathComponent
        let ext = url.pathExtension.lowercased()
        let filename = UUID().uuidString + (ext.isEmpty ? "" : ".\(ext)")
        var media = MediaAsset(id: old?.id ?? UUID(), name: name, relativePath: filename, kind: .audio,
                               duration: 0, width: 0, height: 0, fps: 0, hasAudio: false, addedAt: .now)
        if UTType(filenameExtension: ext)?.conforms(to: .image) == true {
            guard let image = CGImageSourceCreateWithURL(url as CFURL, nil),
                  let properties = CGImageSourceCopyPropertiesAtIndex(image, 0, nil) as? [CFString: Any],
                  let width = properties[kCGImagePropertyPixelWidth] as? Int,
                  let height = properties[kCGImagePropertyPixelHeight] as? Int, width > 0, height > 0,
                  CIImage(contentsOf: url, options: [.applyOrientationProperty: true]) != nil else {
                throw EditorError("The image cannot be decoded.")
            }
            let rotated = (properties[kCGImagePropertyOrientation] as? Int ?? 1) >= 5
            media.kind = .image
            media.width = rotated ? height : width
            media.height = rotated ? width : height
            media.duration = old?.duration ?? 5
        } else {
            let asset = AVURLAsset(url: url)
            let duration = try await asset.load(.duration).seconds
            let video = try await asset.loadTracks(withMediaType: .video).first
            let audio = try await asset.loadTracks(withMediaType: .audio).first
            guard duration.isFinite, duration > 0, video != nil || audio != nil,
                  try await asset.load(.isPlayable), try await !asset.load(.hasProtectedContent) else {
                throw EditorError("No playable video or audio track was found.")
            }
            guard duration <= ClipProject.maximumDuration else {
                throw EditorError("Choose media no longer than 31 days.")
            }
            media.duration = duration
            media.hasAudio = audio != nil
            if let video {
                let size = try await video.load(.naturalSize)
                let transform = try await video.load(.preferredTransform)
                let bounds = CGRect(origin: .zero, size: size).applying(transform)
                media.width = Int(bounds.width.rounded())
                media.height = Int(bounds.height.rounded())
                media.fps = Double(try await video.load(.nominalFrameRate))
                media.kind = .video
            }
        }
        if let old, media.kind != old.kind || (media.kind != .image && media.duration + 0.0001 < requiredDuration) || (old.hasAudio && !media.hasAudio) {
            throw EditorError("Choose a \(old.kind.rawValue) file with the original tracks and enough duration for the existing cuts.")
        }
        try Task.checkCancellation()
        // The enclosing batch is private until every chosen file has been inspected.
        try copyFile(url, to: directory.appendingPathComponent(filename))
        return media
    }
}

extension EditorStore {
    var busy: Bool { isImporting || isProcessingTool || isExporting }

    func presentImportMediaPanel(addToTimeline: Bool = true) {
        guard !isImporting else { return }
        let panel = NSOpenPanel()
        panel.title = addToTimeline ? "Import and Add to Timeline" : "Import into Library"
        panel.allowedContentTypes = [.movie, .audio, .image]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.prompt = "Import"
        if panel.runModal() == .OK {
            let urls = panel.urls
            Task { await importFiles(urls, addToTimeline: addToTimeline) }
        }
    }

    func importMedia(from sourceURL: URL, autoAddToTimeline: Bool = true) {
        Task { await importFiles([sourceURL], addToTimeline: autoAddToTimeline) }
    }

    func presentRelinkPanel(_ asset: MediaAsset) {
        let panel = NSOpenPanel()
        panel.title = "Relink “\(asset.name)”"
        panel.allowedContentTypes = asset.kind == .video ? [.movie] : asset.kind == .audio ? [.audio] : [.image]
        panel.prompt = "Relink"
        if panel.runModal() == .OK, let url = panel.url {
            Task { await relink(asset, to: url) }
        }
    }

    func relink(_ asset: MediaAsset, to url: URL) async {
        await importFiles([url], addToTimeline: false, replacing: asset)
    }

    func importFiles(_ urls: [URL], addToTimeline: Bool, replacing old: MediaAsset? = nil) async {
        guard !urls.isEmpty, !busy, let library else { return }
        errorBanner = nil
        let id = project.id
        let task = Task {
            do {
                try Task.checkCancellation()
                try await stage(urls, in: library, projectID: id, addToTimeline: addToTimeline, replacing: old)
            } catch is CancellationError {
                statusBanner = old == nil ? "Import cancelled" : "Relink cancelled"
            } catch {
                errorBanner = error.localizedDescription
            }
        }
        importTask = task
        defer { importTask = nil; importStatus = "" }
        await withTaskCancellationHandler { await task.value } onCancel: { task.cancel() }
    }

    private func stage(_ urls: [URL], in library: ProjectLibrary, projectID: UUID,
                       addToTimeline: Bool, replacing old: MediaAsset?) async throws {
        let batch = try ImportBatch(library)
        var published = false
        defer { if !published { batch.finish() } }
        let duration = old.map { asset in
            project.clips.filter { $0.mediaId == asset.id }.map(\.sourceEnd).max() ?? 0
        } ?? 0
        var imported: [MediaAsset] = []
        var failures: [String] = []
        for (index, url) in urls.enumerated() {
            try Task.checkCancellation()
            guard project.id == projectID else { break }
            importStatus = old.map { "Relinking \($0.name)…" } ?? "Importing \(index + 1) of \(urls.count)"
            do {
                imported.append(try await MediaImporter.copy(url, into: batch.directory, replacing: old, requiredDuration: duration))
            } catch {
                failures.append("\(url.lastPathComponent) — \(error.localizedDescription)")
            }
        }
        try Task.checkCancellation()
        guard project.id == projectID else { throw EditorError("The project changed during import. No clips were added.") }
        if !failures.isEmpty { errorBanner = "Couldn’t import \(failures.joined(separator: "\n"))" }
        guard let first = imported.first else { return }

        let replaceIndex = old.flatMap { project.mediaPool.firstIndex(of: $0) }
        if let old {
            guard replaceIndex != nil, imported.count == 1,
                  project.clips.allSatisfy({ first.kind == .image || $0.mediaId != old.id || $0.sourceEnd <= first.duration + 0.0001 }) else {
                throw EditorError("The edit changed during relinking. Try again.")
            }
        }
        _ = try batch.publish(imported)
        published = true
        pendingImports.append(batch)
        if let replaceIndex {
            edit("Relink Media") { $0.mediaPool[replaceIndex] = first }
            statusBanner = "Relinked \(first.name)"
        } else {
            var libraryOnly = 0
            edit("Import Media", preview: addToTimeline) { draft in
                draft.mediaPool.append(contentsOf: imported)
                if addToTimeline {
                    for asset in imported {
                        let clip = draft.append(asset)
                        if clip.timelineEnd > ClipProject.maximumDuration {
                            draft.clips.removeLast()
                            libraryOnly += 1
                        } else {
                            selectClip(clip.id)
                        }
                    }
                }
            }
            if libraryOnly > 0 {
                errorBanner = "Some files were added only to the library because the timeline is limited to 31 days."
            }
            statusBanner = imported.count == 1 ? "Imported \(imported[0].name)" : "Imported \(imported.count) items"
        }
        autosave()
    }
}
