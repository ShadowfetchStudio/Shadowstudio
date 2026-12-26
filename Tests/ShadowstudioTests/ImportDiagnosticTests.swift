import Testing
import VideoShadows
@testable import VideoShadowsUI

@MainActor
struct ImportDiagnosticTests {
    @Test func unbundledDeskExplainsMissingHelper() async throws {
        let desk = ImportDesk()
        let model = desk.model
        try #require(model.engine == nil, "Run this SwiftPM check without a development engine override.")
        await model.start()
        await model.start()
        #expect(model.statusText == "Engine unavailable")
        #expect(ActivityBar(model: model).engineHealth == .problem("Engine unavailable"))
        #expect(model.notices.count == 1)
        let notice = try #require(model.notices.first)
        #expect(notice.kind == .error)
        #expect(notice.detail.contains("Import engine"))
        #expect(notice.detail.contains("Reinstall Shadow Studio"))
        #expect(model.log.filter { $0.level == "error" }.map(\.message) == [notice.title + " " + notice.detail])
        model.dismiss(notice)
        #expect(model.notices.isEmpty)
        #expect(model.statusText == "Engine unavailable")
        await desk.shutdown()
    }

    @Test func intentionalPreviewStillStartsQuietly() async {
        let model = AppModel(engine: nil)
        await model.start()
        #expect(model.statusText == "Preview")
        #expect(model.notices.isEmpty)
        #expect(model.log.isEmpty)
        await model.shutdown()
    }
}
