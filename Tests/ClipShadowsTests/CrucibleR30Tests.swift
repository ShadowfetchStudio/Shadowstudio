import AVFoundation
import Foundation
import Synchronization
import Testing
@testable import ClipShadows

@Suite("Crucible R30", .hangGuard)
struct CrucibleR30Tests {
    #if DEBUG
    private final class Worker: @unchecked Sendable {
        weak var reads: SampleReads?
        weak var reader: AVAssetReader?
        init(_ reads: SampleReads, _ reader: AVAssetReader) {
            self.reads = reads
            self.reader = reader
        }
    }

    /// Hold each private dispatch worker after its first real sample. Never park
    /// a cooperative thread or let the test own any reader across cancellation.
    private final class ScanGate: Sendable {
        private let workers = Mutex([Worker]())
        private let resume = DispatchSemaphore(value: 0)
        private let timedOut = Mutex(false)
        func observe(_ reads: SampleReads, _ event: SampleReads.WorkerEvent) {
            guard case let .receivedSample(reader) = event else { return }
            let first = workers.withLock { workers in
                guard !workers.contains(where: { $0.reads === reads }) else { return false }
                workers.append(Worker(reads, reader))
                return true
            }
            if first && resume.wait(timeout: .now() + 15) == .timedOut {
                timedOut.withLock { $0 = true }
            }
        }
        var occupied: Bool {
            workers.withLock {
                $0.count == MediaPreviews.maxConcurrentScans && $0.allSatisfy { $0.reader != nil && $0.reads != nil }
            } && !timedOut.withLock { $0 }
        }
        var stillHeld: Int {
            workers.withLock { $0.filter { $0.reader != nil && $0.reads != nil }.count }
        }
        var expired: Bool { timedOut.withLock { $0 } }
        var drained: Bool { workers.withLock { $0.allSatisfy { $0.reader == nil && $0.reads == nil } } }
        func open() { for _ in 0..<MediaPreviews.maxConcurrentScans { resume.signal() } }
    }

    /// Hold the real reader queues after sample delivery, across cancellation and retry.
    /// Bound this fixture to two waves. Never wait on the Swift cooperative pool.
    @Test func retriesWhileCancelledWorkersDrainRespectTheScanLimit() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let tone = try fixture.tone("draining", duration: 1)
        let url = fixture.root.appending(path: tone.relativePath)
        let gate = ScanGate()
        defer { gate.open(); gate.open(); gate.open() }
        let previews = MediaPreviews { url, duration in
            try await SampleReads.$probe.withValue({ reads, event in gate.observe(reads, event) }) {
                try await AudioAnalysis.scan(url, start: 0, end: duration, waveformOnly: true).peaks
            }
        }

        let limit = MediaPreviews.maxConcurrentScans
        var peak = 0
        for attempt in 1...(2 * limit) {
            let consumer = Task { try await previews.waveform(for: tone, in: fixture.root) }
            defer { consumer.cancel() }
            try #require(try await observed {
                let state = await previews.waveformActivity(for: url)
                return gate.stillHeld == attempt || (state.queued == 1 && state.waiters == 1)
            })
            let admitted = gate.stillHeld == attempt
            consumer.cancel()
            await #expect(throws: CancellationError.self) { try await consumer.value }
            try #require(try await observed {
                let state = await previews.waveformActivity(for: url)
                return state.waiters == 0 && state.queued == 0
            })
            let count = gate.stillHeld
            peak = max(peak, count)
            print("waveform-retry attempt=\(attempt) live-workers=\(count) admitted=\(admitted)")
            try #require(!gate.expired)
            if !admitted { break }
        }
        #expect(peak >= 1)
        #expect(peak <= limit, "Cancelled workers retained \(peak) readers with a scan limit of \(limit)")
        gate.open()
        gate.open()
        try #require(try await observed { gate.drained })
        try #require(try await observed { await previews.waveformActivity(for: url).running == 0 })
        gate.open()
        let retry = try await previews.waveform(for: tone, in: fixture.root)
        #expect((retry.max() ?? 0) > 0.4)
        try #require(try await observed { gate.drained })
        #expect(!gate.expired)
    }
    #endif

    private func observed(_ check: () async -> Bool) async throws -> Bool {
        let deadline = ContinuousClock.now + .seconds(5)
        repeat {
            if await check() { return true }
            // Let utility-priority decoders and the actor run between probes.
            try await Task.sleep(for: .milliseconds(1))
        } while ContinuousClock.now < deadline
        return false
    }

    /// SS30-01: Cancelling a waveform request that is waiting for a scan slot must
    /// unwind promptly instead of hanging until one of the active scans completes.
    @Test func queuedWaveformScanCancelsPromptlyWhileSlotsAreFull() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        #if DEBUG
        let gate = ScanGate()
        defer { gate.open() }
        let previews = MediaPreviews { url, duration in
            try await SampleReads.$probe.withValue({ reads, event in
                if duration == 600 { gate.observe(reads, event) }
            }) {
                try await AudioAnalysis.scan(url, start: 0, end: duration, waveformOnly: true).peaks
            }
        }
        #else
        let previews = MediaPreviews()
        #endif

        // Create one 600s tone and clone it 4 times so all 4 scan slots remain occupied
        // long enough for a 5th scan to queue in scanWaiters.
        let template = try fixture.tone("slot-blocker-0", duration: 600)
        let templateURL = fixture.root.appending(path: template.relativePath)
        var active: [(MediaAsset, URL)] = [(template, templateURL)]
        for i in 1..<MediaPreviews.maxConcurrentScans {
            let copyName = "slot-blocker-\(i).wav"
            let copyURL = fixture.root.appending(path: copyName)
            try FileManager.default.copyItem(at: templateURL, to: copyURL)
            var asset = template
            asset.id = UUID()
            asset.name = "slot-blocker-\(i)"
            asset.relativePath = copyName
            active.append((asset, copyURL))
        }
        let queuedSound = try fixture.tone("queued-cancel", duration: 2)
        let queuedURL = fixture.root.appending(path: queuedSound.relativePath)

        // Start 4 scans to fill all slots.
        let blockers = active.map { asset, url in
            Task { try await previews.waveform(for: asset, url: url) }
        }
        defer { blockers.forEach { $0.cancel() } }

        #if DEBUG
        let occupied = try await observed { gate.occupied }
        if !occupied {
            let state = await previews.waveformActivity(for: queuedURL)
            print("waveform-admission held=\(gate.stillHeld) expired=\(gate.expired) running=\(state.running) queued=\(state.queued)")
            blockers.forEach { $0.cancel() }
            gate.open()
            for blocker in blockers { _ = await blocker.result }
            try #require(try await observed { await previews.waveformActivity(for: queuedURL).running == 0 })
            try #require(try await observed { gate.drained })
        }
        try #require(occupied)
        #endif
        try #require(try await observed {
            await previews.waveformActivity(for: queuedURL).running == MediaPreviews.maxConcurrentScans
        })

        // Start a 5th scan (must queue in scanWaiters), then cancel it immediately.
        let queued = Task { try await previews.waveform(for: queuedSound, url: queuedURL) }
        defer { queued.cancel() }
        try #require(try await observed {
            let state = await previews.waveformActivity(for: queuedURL)
            return state.running == MediaPreviews.maxConcurrentScans && state.queued == 1 && state.waiters == 1
        })

        let cancelStart = ContinuousClock.now
        queued.cancel()
        await #expect(throws: CancellationError.self) {
            _ = try await queued.value
        }
        let cancelElapsed = cancelStart.duration(to: .now)
        // Before the fix, queued.value waits for one of the 600s blocker scans to finish.
        // After the fix, acquireScanSlot() cancels immediately (< 100ms).
        #expect(cancelElapsed < .milliseconds(100), "Queued waveform scan took \(cancelElapsed) to cancel")

        // Cancelling the last listener must also retire the queued decoder while every slot is held.
        try #require(try await observed {
            let state = await previews.waveformActivity(for: queuedURL)
            return state.queued == 0 && state.waiters == 0
        })
        #if DEBUG
        try #require(gate.occupied)
        #endif
        // Cancel blockers and verify the actor still functions cleanly without leaked slots.
        blockers.forEach { $0.cancel() }
        for blocker in blockers {
            await #expect(throws: CancellationError.self) { try await blocker.value }
        }
        try #require(try await observed { await previews.waveformActivity(for: queuedURL).running == 0 })
        #if DEBUG
        #expect(gate.occupied)
        gate.open()
        try #require(try await observed { gate.drained })
        #endif
        let peaks = try await previews.waveform(for: queuedSound, url: queuedURL)
        #expect((peaks.max() ?? 0) > 0.4)
    }
}
