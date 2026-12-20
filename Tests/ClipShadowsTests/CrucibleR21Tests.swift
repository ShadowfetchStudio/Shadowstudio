import StudioTestSupport
import Foundation
import Testing
@testable import ClipShadows

struct CrucibleR21Tests {
    @MainActor @Test func beginToolRefusesToStartWhileExporting() async throws {
        let dir = StudioTestSpace.root.appendingPathComponent("cs-r21-\(UUID())", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let store = EditorStore(root: dir, previewEnabled: false)
        store.isExporting = true
        var ran = false
        store.beginTool("Should Not Run") {
            ran = true
        }
        try await Task.sleep(for: .milliseconds(50))
        #expect(!store.isProcessingTool, "beginTool must not start while export is active")
        #expect(!ran, "Tool closure must not run concurrently with export")
        store.isExporting = false
    }
}
