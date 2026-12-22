import Foundation
import Testing
@testable import ClipShadows

/// Projects and imported copies move to the Trash. These tests use their own folder, never the real Trash.
@Suite(.serialized, .hangGuard)
@MainActor
struct ProjectTrashTests {
    private final class Bin: Sendable {
        let folder: URL
        init(_ root: URL) throws {
            folder = root.appending(path: "Bin", directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        var names: Set<String> { Set((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []) }
        func can(refusing: @escaping @Sendable (URL) -> Bool = { _ in false }) -> TrashCan {
            TrashCan { [folder] url in
                if refusing(url) { throw CocoaError(.fileWriteOutOfSpace) }
                let place = folder.appending(path: url.lastPathComponent)
                try FileManager.default.moveItem(at: url, to: place)
                return place
            }
        }
        /// As Finder does: under the name in the Trash, in the folder the file left.
        func putBack(_ name: String, to directory: URL) throws {
            try FileManager.default.moveItem(at: folder.appending(path: name), to: directory.appending(path: name))
        }
    }

    /// A project whose two clips use one real file in the library.
    private func add(_ name: String, using files: [String], to library: ProjectLibrary) throws -> ProjectLibrary.Revision {
        var project = Fixture.project()
        project.name = name
        project.mediaPool[0].relativePath = files[0]
        for file in files.dropFirst() {
            var asset = project.mediaPool[0]
            asset.id = UUID()
            asset.relativePath = file
            project.mediaPool.append(asset)
        }
        for file in files where !FileManager.default.fileExists(atPath: library.media.appending(path: file).path) {
            try Data(repeating: 7, count: 1_000).write(to: library.media.appending(path: file))
        }
        return try library.create(project)
    }

    private func exists(_ name: String, in library: ProjectLibrary) -> Bool {
        FileManager.default.fileExists(atPath: library.media.appending(path: name).path)
    }

    @Test func sharedMediaStaysUntilNoProjectNeedsIt() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let library = try ProjectLibrary(root: fixture.root)
        let bin = try Bin(fixture.root)
        let shared = "\(UUID()).mov"
        let first = try add("First", using: [shared], to: library)
        let second = try add("Second", using: [shared], to: library)
        let editor = EditorStore(root: fixture.root, previewEnabled: false, trashCan: bin.can())
        editor.newProject(named: "Open", canvas: .hd1080p16x9, fps: .fps30)

        try await editor.trashProject(first.url)
        #expect(!FileManager.default.fileExists(atPath: first.url.path))
        #expect(bin.names == ["First \(first.url.lastPathComponent)"])
        #expect(try await editor.unusedMedia().urls.isEmpty)
        #expect(exists(shared, in: library))

        try await editor.trashProject(second.url)
        let offered = try await editor.unusedMedia()
        #expect(offered.urls.map(\.lastPathComponent) == [shared])
        #expect(offered.bytes == 1_000)
        #expect(exists(shared, in: library), "nothing moves before the person agrees")
        try await editor.trashUnusedMedia(offered)
        #expect(!exists(shared, in: library) && bin.names.contains(shared))
        #expect(editor.statusBanner == "Moved 1 file to the Trash")

        // Put Back restores a project that opens with its media.
        try bin.putBack("First \(first.url.lastPathComponent)", to: first.url.deletingLastPathComponent())
        try bin.putBack(shared, to: library.media)
        #expect(try library.list().map(\.name).sorted() == ["First", "Open"])
        editor.openProject(first.url)
        #expect(editor.project.name == "First" && editor.errorBanner == nil)
        #expect(try await editor.unusedMedia().urls.isEmpty)
    }

    @Test func confirmingAProjectThenOffersItsMedia() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let library = try ProjectLibrary(root: fixture.root)
        let bin = try Bin(fixture.root)
        let file = "\(UUID()).mov"
        let old = try add("Old", using: [file], to: library)
        let editor = EditorStore(root: fixture.root, previewEnabled: false, trashCan: bin.can())
        editor.newProject(named: "Open", canvas: .hd1080p16x9, fps: .fps30)
        let entry = try #require(try library.list().first { $0.name == "Old" })
        let ask = TrashPrompt.project(entry, try library.files(of: old.url))
        #expect(ask.title == "Move “Old” to the Trash?")
        let next = try #require(await ask.confirm(in: editor))
        guard case .media(let files) = next else { Issue.record("\(next)"); return }
        #expect(files.urls.map(\.lastPathComponent) == [file])
        #expect(await next.confirm(in: editor) == nil)
        #expect(bin.names == ["Old \(old.url.lastPathComponent)", file])
        #expect(await TrashPrompt.unusedMedia(in: editor) == .nothingUnused)
    }

    /// Two projects in the Trash can be told apart, and either one comes back whole.
    @Test func trashedProjectsCarryTheirNames() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let library = try ProjectLibrary(root: fixture.root)
        let bin = try Bin(fixture.root)
        var saved: [String: ProjectLibrary.Revision] = [:]
        for name in ["Birthday", "Trip: 1/2"] {
            var revision = try add(name, using: ["\(UUID()).mov"], to: library)
            var next = revision.project
            next.markers = []
            next.updatedAt = Date(timeIntervalSince1970: 2_000_000_000)
            revision = try library.save(next, replacing: revision)
            saved[name] = revision
            try library.trash(revision.url, to: bin.can())
        }
        let birthday = try #require(saved["Birthday"])
        #expect(try library.list().isEmpty)
        #expect(bin.names.count == 4 && bin.names.filter { $0.hasPrefix("Birthday ") }.count == 2)
        #expect(bin.names.filter { $0.hasPrefix("Trip- 1-2 ") }.count == 2)

        let folder = birthday.url.deletingLastPathComponent()
        for name in bin.names where name.hasPrefix("Birthday ") { try bin.putBack(name, to: folder) }
        // Its media counts as used even before Projects is opened.
        #expect(try library.unusedMedia().urls.map(\.lastPathComponent) == [saved["Trip: 1/2"]!.project.mediaPool[0].relativePath])
        let entry = try #require(try library.list().first)
        #expect(entry.url.standardizedFileURL == birthday.url.standardizedFileURL && entry.canRecover)
        #expect(try ProjectLibrary.encoded(library.open(entry.url).project) == ProjectLibrary.encoded(birthday.project))
        #expect(Set(try FileManager.default.contentsOfDirectory(atPath: folder.path))
            == [birthday.url.lastPathComponent, library.backupURL(birthday.url).lastPathComponent])
    }

    /// The first version kept one project beside the folder. A returned copy never replaces a newer one.
    @Test func theOldestProjectAndConflictsAreSafe() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let library = try ProjectLibrary(root: fixture.root)
        let bin = try Bin(fixture.root)
        var project = Fixture.project()
        project.name = "First ever"
        try ProjectLibrary.encoded(project).write(to: library.legacyURL)
        try library.trash(library.legacyURL, to: bin.can())
        #expect(bin.names == ["First ever project.json"])
        try bin.putBack("First ever project.json", to: library.directory)
        #expect(try library.list().map(\.name) == ["First ever"])

        project.name = "Newer"
        let newer = try library.create(project)
        project.name = "Older"
        let stray = newer.url.deletingLastPathComponent().appending(path: "Older \(newer.url.lastPathComponent)")
        try ProjectLibrary.encoded(project).write(to: stray)
        #expect(Set(try library.list().map(\.name)) == ["First ever", "Newer"])
        #expect(FileManager.default.fileExists(atPath: stray.path), "neither copy is lost")
    }

    @Test func theOpenProjectIsRefused() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let bin = try Bin(fixture.root)
        let editor = EditorStore(root: fixture.root, previewEnabled: false, trashCan: bin.can())
        editor.newProject(named: "Open", canvas: .hd1080p16x9, fps: .fps30)
        let url = try #require(editor.revision?.url)
        await #expect(throws: EditorError("This project is open. Open another project first.")) { try await editor.trashProject(url) }
        #expect(FileManager.default.fileExists(atPath: url.path) && bin.names.isEmpty)
        await #expect(throws: EditorError.self) { try await editor.trashProject(fixture.root.appending(path: "Elsewhere.json")) }
    }

    @Test func aFailedMoveLeavesTheProjectWhole() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let library = try ProjectLibrary(root: fixture.root)
        let bin = try Bin(fixture.root)
        let file = "\(UUID()).mov"
        var saved = try add("Old", using: [file], to: library)
        var changed = saved.project
        changed.name = "Renamed"
        saved = try library.save(changed, replacing: saved)
        try library.activate(saved)
        let url = saved.url, backup = library.backupURL(url)
        let bytes = try Data(contentsOf: url), previous = try Data(contentsOf: backup)
        // The previous save moves, then the disk is full.
        #expect(throws: EditorError.self) { try library.trash(url, to: bin.can { $0.pathExtension == "json" }) }
        #expect(try Data(contentsOf: url) == bytes && Data(contentsOf: backup) == previous)
        #expect(try library.current()?.project.name == "Renamed")
        #expect(bin.names.isEmpty)

        try library.trash(url, to: bin.can())
        #expect(bin.names == ["Renamed \(url.lastPathComponent)", "Renamed \(backup.lastPathComponent)"])
        #expect(try library.current() == nil, "launch must not look for a project in the Trash")

        let offered = try library.unusedMedia()
        #expect(offered.urls.count == 1)
        #expect(throws: EditorError.self) { _ = try library.trashUnusedMedia(offered, keeping: [], to: bin.can { _ in true }) }
        #expect(exists(file, in: library))
    }

    @Test func mediaThatMayStillBeNeededIsKept() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let library = try ProjectLibrary(root: fixture.root)
        let bin = try Bin(fixture.root)
        let files = (0..<2).map { _ in "\(UUID()).mov" }
        let saved = try add("Open", using: files, to: library)
        try library.activate(saved)
        let editor = EditorStore(root: fixture.root, previewEnabled: false, trashCan: bin.can())
        // Removed from the project twice over, so no save lists it. Undo still can.
        editor.edit("Remove") { $0.mediaPool.removeLast() }
        #expect(editor.flush())
        #expect(try await editor.unusedMedia().urls.isEmpty, "the previous save lists it")
        editor.edit("Rename") { $0.name = "Open 2" }
        #expect(editor.flush())
        #expect(try library.unusedMedia().urls.map(\.lastPathComponent) == [files[1]])
        #expect(try await editor.unusedMedia().urls.isEmpty, "Undo can bring it back")
        editor.openProject(saved.url)
        let offered = try await editor.unusedMedia()
        #expect(offered.urls.map(\.lastPathComponent) == [files[1]])

        // Another project starts to use it before the person agrees.
        _ = try add("Late", using: [files[1]], to: library)
        try await editor.trashUnusedMedia(offered)
        #expect(bin.names.isEmpty && exists(files[1], in: library))
        #expect(editor.statusBanner == "Nothing was moved. This media is in use again.")
    }

    @Test func filesTheAppDidNotNameAndPendingImportsAreNeverOffered() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let library = try ProjectLibrary(root: fixture.root)
        let original = fixture.root.appending(path: "Original.mov")
        try Data([1]).write(to: original)
        try Data([1]).write(to: library.media.appending(path: "Holiday.mov"))
        try FileManager.default.createSymbolicLink(at: library.media.appending(path: "\(UUID()).mov"), withDestinationURL: original)
        try FileManager.default.createDirectory(at: library.media.appending(path: "\(UUID())"), withIntermediateDirectories: true)
        #expect(try library.unusedMedia().urls.isEmpty)

        let batch = try ImportBatch(library)
        var asset = Fixture.project().mediaPool[0]
        asset.relativePath = "\(UUID()).mov"
        try Data([1]).write(to: batch.directory.appending(path: asset.relativePath))
        _ = try batch.publish([asset])
        #expect(exists(asset.relativePath, in: library))
        #expect(try library.unusedMedia().urls.isEmpty, "an import is still being saved")
        batch.finish()
        #expect(try library.unusedMedia().urls.map(\.lastPathComponent) == [asset.relativePath])

        // An unreadable project might need any file.
        let broken = library.directory.appending(path: "Projects/\(UUID().uuidString).json")
        try Data("{".utf8).write(to: broken)
        #expect(throws: EditorError.self) { try library.unusedMedia() }
        try library.trash(broken, to: try Bin(fixture.root).can())
        #expect(try library.unusedMedia().urls.count == 1)
    }
}
