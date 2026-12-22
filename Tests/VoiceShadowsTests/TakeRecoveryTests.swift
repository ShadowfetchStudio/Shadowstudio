import AVFoundation
import Foundation
import StudioTestSupport
import Testing
@testable import VoiceShadows

private var fm: FileManager { .default }

private func hum(seconds: Double) -> AVAudioPCMBuffer {
    let format = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 1)!
    let count = Int(48000 * seconds)
    let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(max(count, 1)))!
    buffer.frameLength = AVAudioFrameCount(count)
    for i in 0..<count { buffer.floatChannelData![0][i] = 0.25 * sin(Float(i) * 0.05) }
    return buffer
}

@MainActor private func openStore(_ root: URL) async -> WorkspaceStore {
    let store = WorkspaceStore(root: root)
    await store.openLibrary()
    return store
}

private func makeRoot() -> URL { StudioTestSpace.root.appendingPathComponent("vs-recover-\(UUID())") }

/// Copies a take while its writer is still open, which leaves the same file as a killed recorder:
/// audio on disk behind a header that declares none.
private func writeInterruptedTake(_ url: URL, seconds: Double, age: TimeInterval = 3600) throws {
    let live = url.deletingLastPathComponent().appendingPathComponent("live-\(UUID()).wav")
    let capture = try InputCapture(format: hum(seconds: 0).format, destination: live)
    for _ in 0..<Int(seconds * 10) { capture.consume(hum(seconds: 0.1)) }
    try fm.copyItem(at: live, to: url)
    capture.finish()
    try fm.removeItem(at: live)
    try fm.setAttributes([.modificationDate: Date(timeIntervalSinceNow: -age)], ofItemAtPath: url.path)
}

@MainActor @Suite struct TakeRecoveryTests {
    @Test func aKilledRecordingIsRecoveredOnceWithoutTouchingTheOriginal() async throws {
        let root = makeRoot()
        defer { try? fm.removeItem(at: root) }
        let first = await openStore(root)
        let take = first.makeNewRecordingURL()
        try writeInterruptedTake(take, seconds: 20)
        let original = try Data(contentsOf: take)
        #expect((try? WorkspaceStore.analyzeWAV(at: take))?.duration ?? 0 == 0, "The fixture must be unreadable")

        let store = await openStore(root)
        let voice = try #require(store.references.first)
        #expect(store.references.count == 1)
        #expect(voice.name.hasPrefix("Recovered Take"))
        #expect(voice.audioFilename != take.lastPathComponent)
        #expect(voice.duration >= 19)
        #expect(voice.peakDb > -30)
        #expect(try WorkspaceStore.analyzeWAV(at: store.audioURL(for: voice)).duration == voice.duration)
        #expect(store.statusBanner?.contains("Recovered") == true)
        #expect(try Data(contentsOf: take) == original)

        let again = await openStore(root)
        #expect(again.references.map(\.id) == [voice.id])
        // Removing the recovered voice must not bring it back at the next launch.
        try fm.removeItem(at: again.audioURL(for: voice))
        again.references = []
        #expect(again.saveLibrary())
        #expect(await openStore(root).references.isEmpty)
        #expect(try Data(contentsOf: take) == original)
    }

    @Test func aFinishedTakeThatWasNeverListedIsRecovered() async throws {
        let root = makeRoot()
        defer { try? fm.removeItem(at: root) }
        let take = await openStore(root).makeNewRecordingURL()
        let capture = try InputCapture(format: hum(seconds: 0).format, destination: take)
        capture.consume(hum(seconds: 4))
        capture.finish()
        // Another copy of the app is about to list a file this new.
        #expect(await openStore(root).references.isEmpty)
        try fm.setAttributes([.modificationDate: Date(timeIntervalSinceNow: -3600)], ofItemAtPath: take.path)
        #expect(await openStore(root).references.map(\.duration) == [4])
    }

    @Test func aTakeBeingRecordedIsLeftAlone() async throws {
        let root = makeRoot()
        defer { try? fm.removeItem(at: root) }
        let take = await openStore(root).makeNewRecordingURL()
        let capture = try InputCapture(format: hum(seconds: 0).format, destination: take)
        for _ in 0..<40 { capture.consume(hum(seconds: 0.1)) }
        // Even when nothing was written for a while, as during sleep.
        try fm.setAttributes([.modificationDate: Date(timeIntervalSinceNow: -3600)], ofItemAtPath: take.path)
        #expect(await openStore(root).references.isEmpty)
        #expect(capture.finish().frames == 192_000)
        #expect(try WorkspaceStore.analyzeWAV(at: take).duration == 4)
        #expect(try fm.contentsOfDirectory(atPath: take.deletingLastPathComponent().path) == [take.lastPathComponent])
    }

    /// Earlier builds record without a lock.
    @Test func aGrowingTakeWithoutALockIsLeftAlone() async throws {
        let root = makeRoot()
        defer { try? fm.removeItem(at: root) }
        let take = await openStore(root).makeNewRecordingURL()
        try writeInterruptedTake(take, seconds: 4, age: 0)
        let writer = Task.detached {
            let file = try FileHandle(forWritingTo: take)
            defer { try? file.close() }
            while !Task.isCancelled {
                try file.seekToEnd()
                try file.write(contentsOf: Data(count: 4096))
                try? await Task.sleep(for: .milliseconds(100))
            }
        }
        let store = await openStore(root)
        writer.cancel()
        _ = await writer.result
        #expect(store.references.isEmpty)
        // It has stopped now, as if that copy crashed.
        #expect(await openStore(root).references.count == 1)
    }

    @Test func damagedAndEmptyTakesDoNotBlockTheLibrary() async throws {
        let root = makeRoot()
        defer { try? fm.removeItem(at: root) }
        let first = await openStore(root)
        let good = first.makeNewRecordingURL()
        try writeInterruptedTake(good, seconds: 4)
        let bytes = try Data(contentsOf: good)
        var noise = Data("RIFF".utf8)
        noise.append(Data(repeating: 0xFF, count: 9000))
        let bad = [Data(), Data([1]), Data(bytes.prefix(60)), Data(bytes.prefix(4096)), noise]
        for data in bad { try data.write(to: first.makeNewRecordingURL()) }
        for url in try fm.contentsOfDirectory(at: first.referencesDir, includingPropertiesForKeys: nil) {
            try fm.setAttributes([.modificationDate: Date(timeIntervalSinceNow: -3600)], ofItemAtPath: url.path)
        }
        try fm.createDirectory(at: first.makeNewRecordingURL(), withIntermediateDirectories: false)
        try fm.createSymbolicLink(at: first.makeNewRecordingURL(), withDestinationURL: good)
        let before = try fm.contentsOfDirectory(atPath: first.referencesDir.path).count

        let store = await openStore(root)
        #expect(store.libraryReady)
        #expect(store.references.count == 1)
        #expect(store.errorBanner == nil)
        #expect(try fm.contentsOfDirectory(atPath: first.referencesDir.path).count == before + 1)
        // Launch cleanup must keep unfinished takes, however old.
        _ = WorkspaceStore.removeStaleTemporaryFiles(temporary: root, outputs: store.outputsDir,
            references: store.referencesDir, now: Date(timeIntervalSinceNow: 1e7))
        #expect(try Data(contentsOf: good) == bytes)
    }

    @Test func aRecoveredTakeKeepsThePassage() async throws {
        let root = makeRoot()
        defer { try? fm.removeItem(at: root) }
        let first = await openStore(root)
        let live = first.makeNewRecordingURL(), take = first.makeNewRecordingURL()
        let recorder = AudioRecorder(observeDevices: false)
        let capture = try InputCapture(format: hum(seconds: 0).format, destination: live)
        let passage = CalibrationScript.all[1]
        recorder.begin(capture: capture, url: live, script: passage)
        for _ in 0..<40 { capture.consume(hum(seconds: 0.1)) }
        try fm.copyItem(at: live, to: take)
        try fm.setAttributes([.modificationDate: Date(timeIntervalSinceNow: -3600)], ofItemAtPath: take.path)

        let saved = try #require(recorder.stopRecording())
        first.registerRecordedTakeNow(url: saved, script: passage)
        // Listed takes carry no copy of the words in the file.
        #expect(TakePassage(of: saved) == nil)
        #expect(TakePassage(of: take)?.text == passage.text)

        let store = await openStore(root)
        let voice = try #require(store.references.first)
        #expect(voice.isRecoveredTake)
        #expect(voice.transcript == passage.text)
        #expect(voice.scriptTitle == passage.title)
        #expect(voice.needsTranscriptReview, "The reading may have stopped partway")
    }
}
