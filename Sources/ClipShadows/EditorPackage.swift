import StudioKit
import AppKit
import UniformTypeIdentifiers

extension EditorStore {
    func choosePackageDestination() {
        guard let library, hasTimeline, !busy else { return }
        let panel = StudioPanel.folder("Save Project Package", prompt: "Save Package", creating: true,
            message: "Choose a folder. The package includes your edit and the full original files for every clip on the timeline. Unused media stays in the library.")
        guard panel.runModal() == .OK, let folder = panel.url, allowedOutput(folder) else { return }
        let file = ProjectLocation.filename(project.name) + "." + ProjectPackage.fileExtension
        let url = ExportDestination.available(folder.appendingPathComponent(file))
        let snapshot = project
        beginTool("Saving project package…") {
            try await ProjectPackage.write(snapshot, from: library, to: url)
            self.latestReceipt = nil
            self.lastExport = [url]
            self.statusBanner = "Saved \(url.lastPathComponent)"
        }
    }

    func chooseProjectPackage() {
        guard !busy else { return }
        let panel = StudioPanel.files([UTType(exportedAs: ProjectPackage.typeIdentifier, conformingTo: .package)],
            title: "Open Project Package", prompt: "Open Copy",
            message: "Shadow Studio will import an editable copy into your library.")
        panel.treatsFilePackagesAsDirectories = false
        if panel.runModal() == .OK, let url = panel.url { openPackage(url) }
    }

    func openPackage(_ url: URL) {
        guard !busy else {
            errorBanner = "Finish the current task before opening a project package."
            return
        }
        guard let library, flush() else { return }
        beginTool("Opening project package…") {
            let saved = try await ProjectPackage.read(url, into: library)
            self.openProject(saved.url)
            if self.project.id == saved.project.id {
                self.statusBanner = "Opened a copy of \(saved.project.name)"
            }
        }
    }
}
