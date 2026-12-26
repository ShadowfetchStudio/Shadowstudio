import Combine
import Security
import XCTest
@testable import StreamShadows

final class SettingsDiscoveryTests: XCTestCase {
    @MainActor
    func testShortcutSearchMatchesCategoryActionAndChord() {
        let shortcuts = ShortcutsSettingsPane.matching("").flatMap(\.rows)
        XCTAssertEqual(Set(shortcuts.map(\.0)).count, 21)
        XCTAssertEqual(ShortcutsSettingsPane.matching("library rename").first?.rows.first?.1, "Return")
        XCTAssertEqual(ShortcutsSettingsPane.matching("  ⌘⇧L ").first?.rows.first?.0, "Go Live or Stop Stream")
        XCTAssertTrue(ShortcutsSettingsPane.matching("unknown command").isEmpty)
    }

    private struct EmptyKeys: StreamKeyStorage {
        func loadStreamKey(for platform: StreamingPlatform) -> String { "" }
        func saveStreamKey(_ key: String, for platform: StreamingPlatform) -> OSStatus { errSecSuccess }
    }

    @MainActor
    private func withStudio(_ body: (StreamViewModel) throws -> Void) throws {
        let suite = "StreamShadowsSettings-\(UUID())"
        let defaults = TestStorage.makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        try body(StreamViewModel(defaults: defaults, keychain: EmptyKeys(), serverKeychain: EmptyKeys(), browserKeychain: TestWidgetStore()))
    }

    @MainActor
    func testDownloadsOpensWebsiteOnlyAndRecheckDetectsManualInstallation() throws {
        try withStudio { model in
            model.detectedFFmpegPath = nil
            var pages: [String] = []
            model.openFFmpegDownloads { pages.append($0.absoluteString); return true }
            XCTAssertEqual(pages, ["https://ffmpeg.org/download.html#build-mac"])
            XCTAssertTrue(try XCTUnwrap(model.statusBanner).contains("Browse…"))
            XCTAssertNil(model.detectedFFmpegPath)
            XCTAssertFalse(model.isInstallingFFmpeg)
            model.openFFmpegDownloads { _ in false }
            XCTAssertTrue(try XCTUnwrap(model.statusBanner).contains("Couldn’t open"))
            XCTAssertFalse(model.isInstallingFFmpeg)

            let tool = TestStorage.root.appending(path: "ffmpeg-\(UUID())")
            try Data("#!/bin/sh\nexit 0\n".utf8).write(to: tool)
            defer { try? FileManager.default.removeItem(at: tool) }
            model.customFFmpegPath = tool.path
            XCTAssertNil(model.detectedFFmpegPath)
            try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: tool.path)
            model.refreshFFmpegDetection()
            XCTAssertEqual(model.detectedFFmpegPath, tool.path)
        }
    }

    @MainActor
    func testCancelledInstallerCannotFinishItsImmediateReplacement() async throws {
        let model = StreamViewModel(defaults: TestStorage.makeDefaults(), keychain: EmptyKeys(),
                                    serverKeychain: EmptyKeys(), browserKeychain: TestWidgetStore())
        // Join both jobs deterministically. There is no public join or injectable session here.
        // Reflection only reads the existing job handle and is not used to change state.
        func currentJob() throws -> Task<Void, Never> {
            let slot = try XCTUnwrap(Mirror(reflecting: model).descendant("ffmpegInstallTask"))
            return try XCTUnwrap(Mirror(reflecting: slot).children.first?.value as? Task<Void, Never>)
        }

        // The first URL and the second digest fail preflight before any transport or tool write.
        // Start, cancel and restart in one actor turn before either task can report its error.
        model.installFFmpeg(spec: .init(url: URL(string: "fixture://retired")!, expectedSHA256: ""))
        let retired = try currentJob()
        model.cancelFFmpegInstall()
        model.installFFmpeg(spec: .init(url: URL(string: "https://replacement.invalid")!, expectedSHA256: ""))
        let replacement = try currentJob()
        XCTAssertTrue(model.isInstallingFFmpeg)
        var states: [Bool] = []
        var messages: [String] = []
        let busy = model.$isInstallingFFmpeg.dropFirst().sink { states.append($0) }
        let banner = model.$statusBanner.dropFirst().sink { if let text = $0 { messages.append(text) } }
        defer { busy.cancel(); banner.cancel() }
        await retired.value
        await replacement.value
        XCTAssertEqual(states, [false], "Only the replacement may finish the install")
        XCTAssertEqual(messages.count, 1, "A superseded attempt reported a terminal message")
        XCTAssertFalse(messages.contains { $0.contains("HTTPS") })
        XCTAssertTrue(try XCTUnwrap(model.statusBanner).contains("SHA-256"))
        XCTAssertFalse(model.isInstallingFFmpeg)
        model.cancelFFmpegInstall()
        XCTAssertEqual(messages.count, 1)
    }

    @MainActor
    func testReturnInQuickActionsOpensRequestedSettingsTab() throws {
        try withStudio { model in
            var opened = 0
            model.openSettingsHandler = { opened += 1 }
            let commands = model.quickActions
            XCTAssertEqual(commands.prefix(7).first { $0.id == .tool(.workspace) }?.shortcut, "⌘,")
            let cases: [(String, SettingsTab)] = [
                ("Settings", .general), ("General settings", .general), ("⌘,", .general),
                ("Workspace", .general), ("preferences", .general),
                ("broadcast", .broadcast), ("review before live", .broadcast),
                ("confirm", .broadcast), ("reconnect", .broadcast),
                ("settings shortcuts", .shortcuts), ("updates", .updates)
            ]
            for (index, pair) in cases.enumerated() {
                let (query, expected) = pair
                model.showsCommands = true
                let first = try XCTUnwrap(QuickAction.matches(query, in: commands).first, query)
                model.runQuickAction(first.id)
                XCTAssertEqual(opened, index + 1, query)
                XCTAssertEqual(model.settingsTab, expected, query)
                XCTAssertNil(model.studioTool, query)
                XCTAssertFalse(model.showsCommands, query)
                XCTAssertFalse(model.isEncodingActive, query)
            }
            XCTAssertEqual(QuickAction.matches("Recording Settings", in: commands).first?.id, .output(.recording))
            XCTAssertEqual(QuickAction.matches("Go Live", in: commands).first?.id, .tool(.preflight))
        }
    }

    @MainActor
    func testSettingsExplainCurrentStartAndStopBehavior() throws {
        try withStudio { model in
            let broadcast = BroadcastSettingsPane(model: model)
            let shortcuts = ShortcutsSettingsPane(model: model)
            for review in [false, true] {
                for confirm in [false, true] {
                    model.reviewBeforeLive = review
                    model.confirmBeforeStopping = confirm
                    XCTAssertEqual(broadcast.startDescription.contains("Preflight"), review)
                    XCTAssertEqual(broadcast.startDescription.contains("immediately"), !review)
                    XCTAssertEqual(broadcast.stopDescription.contains("asks for confirmation"), confirm)
                    XCTAssertEqual(broadcast.stopDescription.contains("\(Int(StreamViewModel.stopConfirmationThreshold)) seconds"), confirm)
                    XCTAssertEqual(shortcuts.globalStreamDescription.contains("Preflight"), review)
                    XCTAssertTrue(shortcuts.globalStreamDescription.contains("⌘⌥⇧L"))
                    XCTAssertTrue(shortcuts.globalStreamDescription.contains("immediately without confirmation"))
                }
            }
        }
    }
}
