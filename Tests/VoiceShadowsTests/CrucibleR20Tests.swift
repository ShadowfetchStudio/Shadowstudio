import Foundation
import Testing
@testable import VoiceShadows

struct CrucibleR20Tests {
    @MainActor @Test func secondRenderAfterLoadingCancelIsNotKilledByStaleCancelEscalation() async throws {
        // First request reports loading and stalls past cancelGrace without acknowledging cancel.
        // Second request (on a fresh worker) completes cleanly in 0.6s — longer than cancelGrace (0.5s),
        // so if the second render reused the first worker, the stale escalation task would SIGKILL it!
        let fixture = try await GenerationFixture(warm: true, worker: """
            if [ ! -e "$reference.first" ]; then
                : > "$reference.first"
                echo '{"type":"progress","phase":"loading","message":"Loading model"}'
                sleep 3
                exit 0
            fi
            sleep 0.6
            cp "$reference" "$output"
            """)
        defer { fixture.cleanUp() }
        let store = fixture.store
        store.engineWorker.cancelGrace = .milliseconds(500)

        fixture.start()
        try await fixture.wait { store.generationMessage.contains("Loading") }
        store.cancelGeneration()
        try await fixture.wait { !store.isGenerating }

        // Immediately start a second render before the first cancelGrace (500ms) expires.
        fixture.start()
        try await fixture.wait(until: { !store.isGenerating }, limit: .seconds(10))
        #expect(store.generatedClips.count == 1, "Second render failed or was killed by stale cancel escalation: \(store.errorBanner ?? "no error")")
        #expect(store.errorBanner == nil)
    }
}
