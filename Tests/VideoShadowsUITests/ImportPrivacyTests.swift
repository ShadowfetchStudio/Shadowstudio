import Foundation
import StudioTestSupport
import Testing
@testable import VideoShadowsCore
@testable import VideoShadowsUI

@MainActor @Suite("Import privacy", .serialized)
struct ImportPrivacyTests {
    typealias Home = LibraryRestoreTests.Home

    /// SS-023: the report on screen is the report that is saved, and neither holds an address or credential.
    @Test func supportReportIsShownBeforeItIsSaved() async throws {
        let home = try Home()
        defer { try? FileManager.default.removeItem(at: home.root) }
        let model = AppModel(engine: home.client())
        await model.start()
        model.appendLog("info", "Inspecting https://media.example/private-folder/item")
        model.appendLog("error", "{\"access_token\": \"demo-value-only\"}")
        await model.prepareSupportReport()
        let report = try #require(model.supportReport)
        for secret in ["private-folder", "demo-value-only"] { #expect(!report.text.contains(secret)) }
        #expect(report.text.contains("https://media.example"))
        let file = home.root.appending(path: "report.json")
        #expect(!FileManager.default.fileExists(atPath: file.path))
        model.appendLog("info", "Written after the preview")
        await model.save(report, to: file)
        #expect(try String(contentsOf: file, encoding: .utf8) == report.text)
        let mode = try FileManager.default.attributesOfItem(atPath: file.path)[.posixPermissions] as? Int
        #expect(mode == 0o600)
        #expect(model.supportReport == nil)
        await model.shutdown()
    }

    /// SS-040: Remove can be undone until the removed items are erased. Afterwards nothing of them is left.
    @Test func removedItemsCanBeErased() async throws {
        let home = try Home()
        defer { try? FileManager.default.removeItem(at: home.root) }
        try home.library(home.live, item: "erasemarker")
        let model = AppModel(engine: home.client()), undo = UndoManager(), restores = LibraryRestoreTests()
        await model.start()
        #expect(await restores.settle { model.jobs.count == 1 })
        let ids = model.jobs.map(\.id)
        await model.remove(ids, undoManager: undo)
        #expect(undo.canUndo && model.removedJobs.count == 1)
        undo.undo()
        #expect(await restores.settle { model.jobs.count == 1 && model.removedJobs.isEmpty })
        await model.remove(ids, undoManager: undo)
        await model.eraseRemoved(undoManager: undo)
        #expect(model.removedJobs.isEmpty && model.jobs.isEmpty)
        #expect(!undo.canUndo && !undo.canRedo)
        await model.shutdown()
        for file in try FileManager.default.contentsOfDirectory(at: home.data, includingPropertiesForKeys: nil) {
            #expect(try Data(contentsOf: file).range(of: Data("erasemarker".utf8)) == nil, "\(file.lastPathComponent)")
        }
    }
}
