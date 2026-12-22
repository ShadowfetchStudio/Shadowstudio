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
}
