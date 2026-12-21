import StudioTestSupport
import Foundation
import Testing
@testable import VoiceShadows

struct CrucibleR25Tests {
    private func makeRawWAV(sampleRate: UInt32, channels: UInt16, bitsPerSample: UInt16, payloadBytes: Int) -> Data {
        var data = Data()
        func appendLE<T: FixedWidthInteger>(_ v: T) {
            var le = v.littleEndian
            withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
        }
        let byteRate = sampleRate * UInt32(channels) * UInt32(bitsPerSample / 8)
        let blockAlign = channels * (bitsPerSample / 8)
        let dataSize = UInt32(payloadBytes)
        let riffSize = UInt32(36) + dataSize
        data.append(contentsOf: "RIFF".utf8)
        appendLE(riffSize)
        data.append(contentsOf: "WAVE".utf8)
        data.append(contentsOf: "fmt ".utf8)
        appendLE(UInt32(16))
        appendLE(UInt16(1)) // PCM
        appendLE(channels)
        appendLE(sampleRate)
        appendLE(byteRate)
        appendLE(blockAlign)
        appendLE(bitsPerSample)
        data.append(contentsOf: "data".utf8)
        appendLE(dataSize)
        data.append(Data(repeating: 0, count: payloadBytes))
        return data
    }

    @Test func undecodableAndLowSampleRateWAVsCannotReplacePreviousExport() throws {
        let folder = StudioTestSpace.root.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let destination = folder.appendingPathComponent("previous.wav")
        try writeWAV(destination, seconds: 0.1)
        let previous = try Data(contentsOf: destination)

        // 1. 64-bit integer PCM (AVAudioFile opens it with length > 0, but AVAudioConverter cannot decode it)
        let pcm64 = folder.appendingPathComponent("pcm64.wav")
        try makeRawWAV(sampleRate: 48_000, channels: 1, bitsPerSample: 64, payloadBytes: 64).write(to: pcm64)
        #expect(throws: Error.self) { try WorkspaceStore.exportWAV(from: pcm64, to: destination) }
        #expect(try Data(contentsOf: destination) == previous)

        // 2. Sub-8 kHz sample rate (100 Hz)
        let lowRate = folder.appendingPathComponent("lowrate.wav")
        try makeRawWAV(sampleRate: 100, channels: 1, bitsPerSample: 16, payloadBytes: 64).write(to: lowRate)
        #expect(throws: Error.self) { try WorkspaceStore.exportWAV(from: lowRate, to: destination) }
        #expect(try Data(contentsOf: destination) == previous)

        // 3. Missing self-export must throw instead of silently succeeding
        let missing = folder.appendingPathComponent("does-not-exist.wav")
        #expect(throws: Error.self) { try WorkspaceStore.exportWAV(from: missing, to: missing) }
    }
}
