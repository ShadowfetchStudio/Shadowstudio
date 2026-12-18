import Foundation
import Testing
@testable import ClipShadows

@Suite(.hangGuard)
struct InterruptedImportTests {
    private let fm = FileManager.default

    private func staged(_ fixture: Fixture, in batch: ImportBatch, _ title: String) async throws -> MediaAsset {
        let tone = try fixture.tone(title)
        return try await MediaImporter.copy(fixture.root.appending(path: tone.relativePath), into: batch.directory)
    }

    /// Emulate a recycled PID after process death, retaining the real on-disk receipt.
    private func abandon(_ batch: ImportBatch) throws {
        let file = batch.ticket.record
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        var entry = try decoder.decode(StagingLedger.Entry.self, from: Data(contentsOf: file))
        entry.started -= 1
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(entry).write(to: file, options: .atomic)
    }

    @Test func abandonedBatchPreservesActivePreviousAndDuplicateProjects() async throws {
        let f = try Fixture()
        defer { f.cleanUp() }
        let library = try ProjectLibrary(root: f.root)
        let batch = try ImportBatch(library)
        let original = try await staged(f, in: batch, "original")
        let active = try await staged(f, in: batch, "active")
        let duplicate = try await staged(f, in: batch, "duplicate")
        let unlisted = try await staged(f, in: batch, "unlisted")
        _ = try batch.publish([original, active, duplicate, unlisted])
        var project = ClipProject()
        project.mediaPool = [original]
        let first = try library.create(project)
        project.mediaPool = [active]
        _ = try library.save(project, replacing: first)
        project.id = UUID()
        project.mediaPool = [duplicate]
        _ = try library.create(project)
        func sweep() -> StagingLedger.Sweep { library.staging.sweep(media: library.media, library: library) }
        #expect(sweep().kept == 1)
        #expect(fm.fileExists(atPath: library.media.appending(path: unlisted.relativePath).path))
        try abandon(batch)
        #expect(sweep().removed.count == 1)
        #expect(try Set(fm.contentsOfDirectory(atPath: library.media.path)) == Set([original, active, duplicate].map(\.relativePath)))
        #expect(sweep().removed.isEmpty)
    }

    @Test func changedOrReplacedCopiesAndUnrelatedFilesSurvive() async throws {
        let f = try Fixture()
        defer { f.cleanUp() }
        let library = try ProjectLibrary(root: f.root)
        let batch = try ImportBatch(library)
        let a = try await staged(f, in: batch, "first")
        let b = try await staged(f, in: batch, "second")
        let c = try await staged(f, in: batch, "third")
        _ = try batch.publish([a, b, c])
        let user = library.media.appending(path: "\(UUID()).wav")
        let replacement = Data("replacement".utf8)
        try replacement.write(to: user)
        try replacement.write(to: library.media.appending(path: a.relativePath), options: .atomic)
        try replacement.write(to: library.media.appending(path: b.relativePath))
        let linked = library.media.appending(path: c.relativePath)
        try fm.removeItem(at: linked)
        try fm.createSymbolicLink(at: linked, withDestinationURL: user)
        try abandon(batch)
        _ = library.staging.sweep(media: library.media, library: library)
        for url in [user, linked] + [a,b].map({ library.media.appending(path: $0.relativePath) }) {
            #expect(try Data(contentsOf: url) == replacement)
        }
    }

    @Test func unreadableManifestDefersCleanupAndSuccessfulRetryIsIdempotent() async throws {
        let f = try Fixture()
        defer { f.cleanUp() }
        let library = try ProjectLibrary(root: f.root)
        let batch = try ImportBatch(library)
        let asset = try await staged(f, in: batch, "temporary")
        _ = try batch.publish([asset])
        try abandon(batch)
        try Data("broken".utf8).write(to: library.legacyURL)
        #expect(library.staging.sweep(media: library.media, library: library).kept == 1)
        #expect(fm.fileExists(atPath: library.media.appending(path: asset.relativePath).path))
        try ProjectLibrary.encoded(ClipProject()).write(to: library.legacyURL)
        #expect(library.staging.sweep(media: library.media, library: library).removed.count == 1)
        #expect(try fm.contentsOfDirectory(atPath: library.media.path).isEmpty)
    }

    @Test func publishConflictRollsBackOnlyTheNewCopies() async throws {
        let f = try Fixture()
        defer { f.cleanUp() }
        let library = try ProjectLibrary(root: f.root)
        let batch = try ImportBatch(library)
        let a = try await staged(f, in: batch, "a")
        let b = try await staged(f, in: batch, "b")
        let existing = library.media.appending(path: b.relativePath)
        try Data([7]).write(to: existing)
        #expect(throws: (any Error).self) { try batch.publish([a,b]) }
        batch.finish()
        #expect(try fm.contentsOfDirectory(atPath: library.media.path) == [b.relativePath])
        #expect(try Data(contentsOf: existing) == Data([7]))
    }

    @Test @MainActor func receiptRetiresAfterFlushAndUndoRedoKeepsMedia() async throws {
        let f = try Fixture()
        defer { f.cleanUp() }
        let library = try ProjectLibrary(root: f.root)
        let store = EditorStore(root: f.root, previewEnabled: false)
        let file = try f.tone("edit")
        await store.importFiles([f.root.appending(path: file.relativePath)], addToTimeline: true)
        #expect(store.flush())
        #expect(try fm.contentsOfDirectory(atPath: library.staging.directory.path).isEmpty)
        store.undoManager.undo()
        #expect(store.flush())
        store.undoManager.redo()
        #expect(store.flush())
        let restored = try #require(try library.current()?.project)
        #expect(restored.clips.count == 1)
        #expect(try fm.contentsOfDirectory(atPath: library.media.path) == restored.mediaPool.map(\.relativePath))
    }
}
