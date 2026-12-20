import StudioKit
import AppKit
import UniformTypeIdentifiers

extension EditorStore {
    func presentSubtitlePanel() {
        let panel = StudioPanel.files(SubtitleFile.Format.allCases.compactMap { UTType(filenameExtension: $0.rawValue) },
            title: "Import Subtitles", prompt: "Import")
        if panel.runModal() == .OK, let file = panel.url { importSubtitles(file) }
    }

    func importSubtitles(_ url: URL) {
        beginTool("Reading subtitles…") {
            let id = self.project.id
            let imported = try await Self.readCaptions(url)
            try Task.checkCancellation()
            guard self.project.id == id else { return }
            self.edit("Import Subtitles") { draft in
                draft.captions += imported
                draft.captions.sort { $0.startTime < $1.startTime }
                self.selectCaption(imported.first?.id)
            }
            self.seek(to: imported[0].startTime)
            self.statusBanner = "Imported \(imported.count) captions"
        }
    }

    nonisolated static let maxSubtitleBytes = 10 * 1024 * 1024

    nonisolated static func readCaptions(_ url: URL) async throws -> [CaptionCue] {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        var info = stat()
        guard stat(url.path, &info) == 0, (info.st_mode & S_IFMT) == S_IFREG else {
            throw EditorError("Choose a regular subtitle file (.srt or .vtt).")
        }
        guard info.st_size <= maxSubtitleBytes else {
            throw EditorError("This subtitle file is larger than 10 MB.")
        }
        let data = try Data(contentsOf: url)
        let encoding: String.Encoding = data.starts(with: [255, 254]) || data.starts(with: [254, 255]) ? .utf16 : .utf8
        guard let text = String(data: data, encoding: encoding) else {
            throw EditorError("Save the subtitle file as UTF-8 or UTF-16 and try again.")
        }
        return try SubtitleFile.parse(text)
    }

    func replaceCaptionText(_ query: String, with replacement: String) {
        guard !query.isEmpty else { return }
        edit("Replace Caption Text") { draft in
            for i in draft.captions.indices {
                draft.captions[i].text = draft.captions[i].text.replacingOccurrences(of: query, with: replacement,
                                                                                   options: [.caseInsensitive])
            }
        }
    }
}
