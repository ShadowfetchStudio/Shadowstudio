import StudioTestSupport
import Foundation
import Testing
@testable import VoiceShadows

struct CrucibleR21Tests {
    @Test func mislabeledMP3IsConvertedToWave() throws {
        let folder = StudioTestSpace.root.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let mp3 = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("fixtures/librivox_sample_128kb.mp3")
        let input = folder.appendingPathComponent("mislabeled.wav")
        let output = folder.appendingPathComponent("reference.wav")
        try FileManager.default.copyItem(at: mp3, to: input)
        _ = try WorkspaceStore.prepareImport(from: input, to: output)
        let data = try Data(contentsOf: output)
        #expect(data.prefix(4) == Data("RIFF".utf8))
        #expect(data.dropFirst(8).prefix(4) == Data("WAVE".utf8))
    }

    @MainActor @Test func openLibraryRejectsInvertedTrimRange() async throws {
        let dir = StudioTestSpace.root.appendingPathComponent("vs-r21-\(UUID())", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let locs = StudioLocations(
            mode: .standard(dir),
            dataRoot: dir,
            runtimeDir: dir,
            engineScript: dir.appendingPathComponent("engine.py"),
            setupScript: dir.appendingPathComponent("setup.sh"),
            runtimeIsCustom: false
        )
        try FileManager.default.createDirectory(at: dir.appendingPathComponent("references"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: dir.appendingPathComponent("outputs"), withIntermediateDirectories: true)
        let refID = UUID()
        let wavName = "ref.wav"
        try Data("RIFF\u{24}\0\0\0WAVE".utf8).write(to: dir.appendingPathComponent("references").appendingPathComponent(wavName))

        let badJSON = """
        {
          "references": [{
            "id": "\(refID.uuidString)",
            "name": "Bad Trim",
            "audioFilename": "\(wavName)",
            "transcript": "hello",
            "source": "imported", "peakDb": -3, "rmsDb": -15, "clipped": false,
            "duration": 20.0,
            "sampleRate": 48000,
            "channels": 1,
            "trimStart": 12.0,
            "trimEnd": 4.0,
            "originalFormat": "WAV",
            "createdAt": "2026-12-20T00:00:00Z"
          }],
          "generatedClips": [],
          "selectedReferenceId": "\(refID.uuidString)"
        }
        """
        try Data(badJSON.utf8).write(to: locs.dataRoot.appendingPathComponent("library.json"))

        let store = WorkspaceStore(locations: locs, requireEngineSource: false, defaults: StudioTestSpace.makeDefaults())
        await store.openLibrary()
        #expect(!store.libraryReady, "Inverted trim range (12.0 > 4.0) must be rejected by LibrarySnapshot.validate()")
        #expect(store.libraryIssue != nil)
    }

    @MainActor @Test func deleteReferenceIsRefusedWhileGenerating() async throws {
        let fixture = try await GenerationFixture(warm: true, worker: """
            echo '{"type":"progress","message":"Working"}'
            sleep 1.5
            cp "$reference" "$output"
            """)
        defer { fixture.cleanUp() }
        let store = fixture.store
        let ref = try #require(store.references.first)

        fixture.start()
        try await fixture.wait { store.isGenerating }
        store.deleteReference(ref)
        #expect(store.references.contains(where: { $0.id == ref.id }), "deleteReference must refuse deleting while generating")
        store.cancelGeneration()
        try await fixture.wait { !store.isGenerating }
    }
}
