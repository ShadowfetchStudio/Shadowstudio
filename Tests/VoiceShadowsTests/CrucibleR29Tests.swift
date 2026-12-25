import Foundation
import StudioTestSupport
import Testing
@testable import VoiceShadows

@Suite("Crucible R29 — WAVLayout malformed fmt chunk boundary")
struct CrucibleR29TakeRecoveryTests {
    /// SS29-04: WAVLayout must reject a WAV whose fmt chunk declares size < 16 instead of
    /// reading past the chunk boundary into the following data chunk.
    @Test func truncatedFmtChunkIsRejected() throws {
        let root = StudioTestSpace.root.appending(path: "r29-wav-\(UUID())", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)

        // Build a malformed WAV: RIFF/WAVE header + "fmt " chunk with size=4 (invalid, must be >=16)
        // followed immediately by a "data" chunk with 64 bytes of payload.
        // Without a fmt size check, WAVLayout reads 16 bytes starting at offset 20, spilling into
        // the "data" chunk header/payload and interpreting arbitrary bytes [12..<14] as frameBytes.
        var wav = Data()
        wav.append(contentsOf: "RIFF".utf8)
        wav.append(contentsOf: [0, 0, 0, 0]) // unfinished size
        wav.append(contentsOf: "WAVE".utf8)
        // Malformed fmt chunk: size = 4, body = [1, 0, 1, 0]
        wav.append(contentsOf: "fmt ".utf8)
        wav.append(contentsOf: [4, 0, 0, 0])
        wav.append(contentsOf: [1, 0, 1, 0])
        // data chunk: 64 bytes of nonzero payload so bytes [12..<14] from fmt offset are nonzero
        wav.append(contentsOf: "data".utf8)
        wav.append(contentsOf: [64, 0, 0, 0])
        wav.append(Data(repeating: 0x02, count: 64))

        let file = root.appending(path: "malformed.wav")
        try wav.write(to: file)

        #expect(throws: (any Error).self) {
            _ = try WAVLayout(file)
        }
    }
}
