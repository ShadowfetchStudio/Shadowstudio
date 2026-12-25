import Foundation
import Testing
@testable import ClipShadows

@Suite("Crucible R30", .hangGuard)
struct CrucibleR30Tests {
    /// SS30-01: Cancelling a waveform request that is waiting for a scan slot must
    /// unwind promptly instead of hanging until one of the active scans completes.
    @Test func queuedWaveformScanCancelsPromptlyWhileSlotsAreFull() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let previews = MediaPreviews()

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

        // Give the 4 blockers a moment to enter acquireScanSlot() and occupy all 4 slots.
        try await Task.sleep(for: .milliseconds(30))

        // Start a 5th scan (must queue in scanWaiters), then cancel it immediately.
        let queued = Task { try await previews.waveform(for: queuedSound, url: queuedURL) }
        try await Task.sleep(for: .milliseconds(15))

        let cancelStart = ContinuousClock.now
        queued.cancel()
        await #expect(throws: CancellationError.self) {
            _ = try await queued.value
        }
        let cancelElapsed = cancelStart.duration(to: .now)
        // Before the fix, queued.value waits for one of the 600s blocker scans to finish.
        // After the fix, acquireScanSlot() cancels immediately (< 100ms).
        #expect(cancelElapsed < .milliseconds(100), "Queued waveform scan took \(cancelElapsed) to cancel")

        // Cancel blockers and verify the actor still functions cleanly without leaked slots.
        blockers.forEach { $0.cancel() }
        for blocker in blockers { _ = try? await blocker.value }
        let peaks = try await previews.waveform(for: queuedSound, url: queuedURL)
        #expect((peaks.max() ?? 0) > 0.4)
    }
}
