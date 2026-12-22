import Foundation
import StudioTestSupport
import Testing
@testable import VoiceShadows

private var fm: FileManager { .default }

@MainActor @Suite struct LibraryIndexTests {
    private let root = StudioTestSpace.root.appendingPathComponent("vs-index-\(UUID())")
    private var index: URL { root.appendingPathComponent("VoiceData/library.json") }
    private var previous: URL { root.appendingPathComponent("VoiceData/library.json.previous") }

    private func open() async -> WorkspaceStore {
        let store = WorkspaceStore(root: root)
        await store.openLibrary()
        return store
    }

    private func clip(_ name: String) -> GeneratedClip {
        GeneratedClip(id: UUID(), referenceId: UUID(), referenceName: name, scriptText: "Sample",
                      audioFilename: "\(name).wav", duration: 1, presetLabel: "Test", createdAt: Date())
    }

    /// Two saves: clip A, then clips A and B.
    private func saveTwice() async -> WorkspaceStore {
        let store = await open()
        store.generatedClips = [clip("A")]
        #expect(store.saveLibrary())
        store.generatedClips.append(clip("B"))
        #expect(store.saveLibrary())
        return store
    }

    @Test func eachSaveKeepsThePreviousIndex() async throws {
        defer { try? fm.removeItem(at: root) }
        let store = await open()
        store.generatedClips = [clip("A")]
        #expect(store.saveLibrary())
        let first = try Data(contentsOf: index)
        store.generatedClips.append(clip("B"))
        #expect(store.saveLibrary())
        #expect(try Data(contentsOf: previous) == first)
        // Saving the same thing again must not use up the older copy.
        #expect(store.saveLibrary())
        #expect(try Data(contentsOf: previous) == first)
    }

    @Test func aDamagedIndexNeverReplacesAGoodPreviousCopy() async throws {
        defer { try? fm.removeItem(at: root) }
        let store = await saveTwice()
        let good = try Data(contentsOf: previous)
        try Data("{damaged".utf8).write(to: index)
        store.generatedClips.append(clip("C"))
        #expect(store.saveLibrary())
        #expect(try Data(contentsOf: previous) == good)
    }

    @Test(arguments: [#"{"version":2,"generatedClips":[],"references":[],"future":"keep"}"#,
                      #"{"version":"2.0","voices":[]}"#])
    func aNewerIndexIsNeverChanged(_ json: String) async throws {
        defer { try? fm.removeItem(at: root) }
        try fm.createDirectory(at: index.deletingLastPathComponent(), withIntermediateDirectories: true)
        let newer = Data(json.utf8)
        try newer.write(to: index)
        let store = await open()
        #expect(!store.libraryReady)
        #expect(store.libraryIssue?.contains("newer version") == true)
        store.saveLibrary()
        #expect(try Data(contentsOf: index) == newer)

        // A newer copy of the app can also save while this one is open.
        try Data(#"{"generatedClips":[],"references":[]}"#.utf8).write(to: index)
        await store.openLibrary()
        #expect(store.libraryReady)
        try newer.write(to: index)
        #expect(!store.saveLibrary())
        #expect(store.saveFailure?.contains("newer version") == true)
        #expect(try Data(contentsOf: index) == newer)
    }

    @Test(arguments: ["{damaged", "", nil])
    func thePreviousIndexOpensOnlyWhenAsked(_ damage: String?) async throws {
        defer { try? fm.removeItem(at: root) }
        _ = await saveTwice()
        let good = try Data(contentsOf: previous)
        if let damage { try Data(damage.utf8).write(to: index) } else { try fm.removeItem(at: index) }
        let store = await open()
        #expect(!store.libraryReady)
        #expect(store.previousLibraryDate != nil)
        #expect((try? Data(contentsOf: index)) == damage.map { Data($0.utf8) })

        await store.openPreviousLibrary()
        #expect(store.libraryReady)
        #expect(store.libraryIssue == nil)
        #expect(store.generatedClips.map(\.referenceName) == ["A"])
        #expect(try Data(contentsOf: index) == good)
        #expect(try Data(contentsOf: previous) == good)
        let kept = index.deletingLastPathComponent().appendingPathComponent("library-unreadable.json")
        #expect((try? Data(contentsOf: kept)) == damage.map { Data($0.utf8) })
        #expect(store.statusBanner?.contains("previous version") == (damage == nil ? nil : true))
    }

    @Test func aDamagedPreviousIndexIsNotOffered() async throws {
        defer { try? fm.removeItem(at: root) }
        _ = await saveTwice()
        for url in [index, previous] { try Data("{damaged".utf8).write(to: url) }
        let store = await open()
        #expect(store.libraryIssue != nil)
        #expect(store.previousLibraryDate == nil)
    }

    @Test func savedIndexesCarryAVersion() async throws {
        defer { try? fm.removeItem(at: root) }
        _ = await saveTwice()
        let saved = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: index)) as? [String: Any])
        #expect(saved["version"] as? Int == 1)
        #expect(await open().generatedClips.count == 2)
    }
}
