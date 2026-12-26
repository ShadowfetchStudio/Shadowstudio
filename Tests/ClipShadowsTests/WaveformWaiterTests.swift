import Foundation
import Synchronization
import Testing
@testable import ClipShadows

/// The decoder can outlive its caller, as a synchronous AVFoundation read can.
/// Its return value and release order are controlled independently of Task cancellation.
@Suite(.serialized, .hangGuard)
struct WaveformWaiterTests {
    private enum Failure: Error { case disconnected }

    private actor Decoder {
        private var calls: [Int: CheckedContinuation<[Float], Error>] = [:]
        private(set) var count = 0
        func read() async throws -> [Float] {
            count += 1
            return try await withCheckedThrowingContinuation { calls[count] = $0 }
        }
        func finish(_ number: Int, with peaks: [Float]) {
            calls.removeValue(forKey: number)?.resume(returning: peaks)
        }
        func fail(_ number: Int) {
            calls.removeValue(forKey: number)?.resume(throwing: Failure.disconnected)
        }
        func cancelAll() {
            let pending = calls.values
            calls.removeAll()
            for item in pending { item.resume(throwing: CancellationError()) }
        }
    }

    private func observed(_ check: () async -> Bool) async throws -> Bool {
        let deadline = ContinuousClock.now + .seconds(3)
        while ContinuousClock.now < deadline {
            if await check() { return true }
            try await Task.sleep(for: .milliseconds(5))
        }
        return false
    }

    @Test func queuedPeersKeepExactlyOneSlotRequestUntilBothCancel() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let capacity = MediaPreviews.maxConcurrentScans
        let tones = try (0...capacity).map { try fixture.tone("queued-\($0)", duration: 1) }
        let decoder = Decoder()
        let previews = MediaPreviews { _, _ in try await decoder.read() }
        let blockers = tones.prefix(capacity).map { tone in
            let url = fixture.root.appending(path: tone.relativePath)
            return Task { try await previews.waveform(for: tone, url: url) }
        }
        defer {
            blockers.forEach { $0.cancel() }
            Task { await decoder.cancelAll() }
        }
        try #require(try await observed { await decoder.count == capacity })
        let tone = tones[capacity]
        let url = fixture.root.appending(path: tone.relativePath)
        let first = Task { try await previews.waveform(for: tone, url: url) }
        let peer = Task { try await previews.waveform(for: tone, url: url) }
        defer { first.cancel(); peer.cancel() }
        try #require(try await observed {
            let state = await previews.waveformActivity(for: url)
            return state.waiters == 2 && state.queued == 1 && state.running == capacity
        })
        first.cancel()
        await #expect(throws: CancellationError.self) { try await first.value }
        let remaining = await previews.waveformActivity(for: url)
        #expect(remaining.waiters == 1 && remaining.queued == 1 && remaining.running == capacity)
        peer.cancel()
        await #expect(throws: CancellationError.self) { try await peer.value }
        try #require(try await observed {
            let state = await previews.waveformActivity(for: url)
            return state.waiters == 0 && state.queued == 0 && state.running == capacity
        })
        #expect(await decoder.count == capacity)
        for index in 1...capacity { await decoder.finish(index, with: [0.5]) }
        for blocker in blockers { #expect(try await blocker.value == [0.5]) }
        #expect(await previews.waveformActivity(for: url).running == 0)
    }

    @Test func cachedWaveformFollowsAReplacementWithTheSameNameSizeAndDate() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let tone = try fixture.tone("voice", duration: 1)
        let silence = try fixture.tone("quiet", duration: 1, silence: 0..<1)
        let url = fixture.root.appending(path: tone.relativePath)
        let quiet = try Data(contentsOf: fixture.root.appending(path: silence.relativePath))
        let files = FileManager.default
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        try files.setAttributes([.modificationDate: date], ofItemAtPath: url.path)
        try #require(try Data(contentsOf: url).count == quiet.count)
        let previews = MediaPreviews()
        let original = try await previews.waveform(for: tone, in: fixture.root)
        try #require((original.max() ?? 0) > 0.4)
        #expect(try await previews.waveform(for: tone, in: fixture.root) == original)
        try quiet.write(to: url, options: .atomic)
        try files.setAttributes([.modificationDate: date], ofItemAtPath: url.path)
        let changed = try await previews.waveform(for: tone, in: fixture.root)
        #expect(changed.count == original.count && changed.allSatisfy { $0 == 0 })
        try files.removeItem(at: url)
        await #expect(throws: EditorError.self) { try await previews.waveform(for: tone, url: url) }
    }

    @Test func replacingSourceDuringDecodeSeparatesListenersAndRejectsOldResult() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let tone = try fixture.tone("moving", duration: 1)
        let url = fixture.root.appending(path: tone.relativePath)
        let decoder = Decoder()
        let previews = MediaPreviews { _, _ in try await decoder.read() }
        let first = Task { try await previews.waveform(for: tone, url: url) }
        defer {
            first.cancel()
            Task { await decoder.cancelAll() }
        }
        try #require(try await observed { await decoder.count == 1 })
        try Data("new source".utf8).write(to: url, options: .atomic)
        let replacement = Task { try await previews.waveform(for: tone, url: url) }
        defer { replacement.cancel() }
        try #require(try await observed { await decoder.count == 2 })
        await decoder.finish(2, with: [0.75])
        #expect(try await replacement.value == [0.75])
        await decoder.finish(1, with: [0.25])
        await #expect(throws: EditorError.self) { try await first.value }
        try #require(try await observed { await previews.waveformActivity(for: url).running == 0 })
        #expect(try await previews.waveform(for: tone, url: url) == [0.75])
        #expect(await decoder.count == 2)
    }

    @Test func cancellingOneWaiterLeavesItsPeerReading() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let tone = try fixture.tone("shared-reader", duration: 1)
        let url = fixture.root.appending(path: tone.relativePath)
        let decoder = Decoder()
        let previews = MediaPreviews { _, _ in try await decoder.read() }
        let finished = Mutex(false)
        let first = Task {
            defer { finished.withLock { $0 = true } }
            return try await previews.waveform(for: tone, url: url)
        }
        let peer = Task { try await previews.waveform(for: tone, url: url) }
        defer {
            first.cancel()
            peer.cancel()
            Task { await decoder.cancelAll() }
        }
        try #require(try await observed { await previews.waveformActivity(for: url).waiters == 2 })
        try #require(try await observed { await decoder.count == 1 })
        first.cancel()
        #expect(try await observed { finished.withLock { $0 } }, "The cancelled request waited for another reader")
        #expect(await previews.waveformActivity(for: url).waiters == 1)
        await decoder.finish(1, with: [0.75])
        await #expect(throws: CancellationError.self) { try await first.value }
        #expect(try await peer.value == [0.75])
        #expect(await decoder.count == 1)
        #expect(await previews.waveformActivity(for: url).running == 0)
    }

    @Test func retiredScanCannotOverwriteItsReplacement() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let tone = try fixture.tone("restart-reader", duration: 1)
        let url = fixture.root.appending(path: tone.relativePath)
        let decoder = Decoder()
        let previews = MediaPreviews { _, _ in try await decoder.read() }
        let first = Task { try await previews.waveform(for: tone, url: url) }
        defer {
            first.cancel()
            Task { await decoder.cancelAll() }
        }
        try #require(try await observed { await decoder.count == 1 })
        first.cancel()
        try #require(try await observed { await previews.waveformActivity(for: url).waiters == 0 })
        let replacement = Task { try await previews.waveform(for: tone, url: url) }
        defer { replacement.cancel() }
        try #require(try await observed { await decoder.count == 2 })
        await decoder.finish(2, with: [0.75])
        #expect(try await replacement.value == [0.75])
        await decoder.finish(1, with: [0.25])
        await #expect(throws: CancellationError.self) { try await first.value }
        try #require(try await observed { await previews.waveformActivity(for: url).running == 0 })
        #expect(try await previews.waveform(for: tone, url: url) == [0.75])
        #expect(await decoder.count == 2)
    }

    @Test func cancelledWaiterDoesNotReceiveItsPeersDecoderError() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let tone = try fixture.tone("failed-reader", duration: 1)
        let url = fixture.root.appending(path: tone.relativePath)
        let decoder = Decoder()
        let previews = MediaPreviews { _, _ in try await decoder.read() }
        let first = Task { try await previews.waveform(for: tone, url: url) }
        let peer = Task { try await previews.waveform(for: tone, url: url) }
        defer {
            first.cancel()
            peer.cancel()
            Task { await decoder.cancelAll() }
        }
        try #require(try await observed { await previews.waveformActivity(for: url).waiters == 2 })
        try #require(try await observed { await decoder.count == 1 })
        first.cancel()
        try #require(try await observed { await previews.waveformActivity(for: url).waiters == 1 })
        await decoder.fail(1)
        await #expect(throws: CancellationError.self) { try await first.value }
        await #expect(throws: Failure.self) { try await peer.value }
        #expect(await previews.waveformActivity(for: url).running == 0)
        let retry = Task { try await previews.waveform(for: tone, url: url) }
        defer { retry.cancel() }
        try #require(try await observed { await decoder.count == 2 })
        await decoder.finish(2, with: [0.5])
        #expect(try await retry.value == [0.5])
    }
}
