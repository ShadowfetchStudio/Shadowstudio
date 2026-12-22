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

    /// SS-023: an address typed without "https://" is refused, shown, logged and reported without what is private in it.
    @Test(arguments: ["demo:demo-value-only@media.example/private-folder?key=demo-value-only", "demo:demo-value-only@127.0.0.1:8080/private-folder",
                      "demo:demo-value-only@[::1]/private-folder", "demo:demo-value-only@münchen.example/private-folder."])
    func aTypedAddressIsNotInTheReport(_ typed: String) async throws {
        let home = try Home()
        defer { try? FileManager.default.removeItem(at: home.root) }
        let model = AppModel(engine: home.client())
        await model.start()
        model.urlText = typed
        await model.inspect()
        let shown = try #require(model.notices.last?.detail)
        #expect(shown.hasPrefix("https://") && !shown.contains("demo-value-only"), "\(shown)")
        // Lines from elsewhere can hold the address as it was typed.
        model.appendLog("warning", "\(typed): No connection")
        await model.prepareSupportReport()
        let report = try #require(model.supportReport?.text)
        for secret in ["private-folder", "demo-value-only"] { #expect(!report.contains(secret), "\(report)") }
        #expect(report.contains("No connection"))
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
