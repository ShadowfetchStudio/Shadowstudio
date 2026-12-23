import Foundation
import StudioTestSupport
import Testing
@testable import VideoShadowsCore
@testable import VideoShadowsUI

/// SS-110. The background queue is a launch job of the person's account. A copy built for tests could switch it off.
@MainActor @Suite("Background queue", .serialized)
struct BackgroundQueueTests {
    private static let shipped = "studio.shadowfetch.shadowstudio"

    @Test func onlyTheShippedAppMayManageLaunchJobs() throws {
        for inherited in [[:], ["VIDEOSHADOWS_LAUNCH_JOBS": "1"]] {
            let environment = inherited.merging(["VIDEOSHADOWS_ENGINE": "/engine"]) { $1 }
            func value(_ app: String?) throws -> String? {
                try #require(EngineLocator.configuration(environment: environment, app: app)).environment["VIDEOSHADOWS_LAUNCH_JOBS"]
            }
            // Where the app is makes no difference, so a queue can still be turned off after the app was moved.
            #expect(try value(Self.shipped) == "1")
            for other in [nil, "", Self.shipped + ".test", "com.example.made-up"] { #expect(try value(other) == nil) }
            // The app's command line starts the engine with these.
            #expect(EngineLocator.environment(inherited, app: Self.shipped)["VIDEOSHADOWS_LAUNCH_JOBS"] == "1")
            #expect(EngineLocator.environment(inherited, app: Self.shipped + ".test")["VIDEOSHADOWS_LAUNCH_JOBS"] == nil)
        }
    }

    @Test func settingsSayWhyATestCopyCannotChangeIt() throws {
        func explanation(_ available: Bool) throws -> String {
            let text = #"{"available": \#(available), "enabled": false, "legacy_active": false, "label": "example"}"#
            return BackgroundSettings.explanation(try JSONDecoder().decode(BackgroundStatus.self, from: Data(text.utf8)))
        }
        #expect(try explanation(false).contains("This is a test copy of Shadow Studio."))
        #expect(try explanation(true) == BackgroundSettings.explanation(nil))
        #expect(BackgroundSettings.explanation(nil).contains("Applications folder"))
    }

    /// The app and the real engine. A stand-in for launchctl comes first in the search path and records any use.
    @Test func aTestCopyLeavesTheQueueOnAndSavesInItsOwnFolder() async throws {
        let home = try LibraryRestoreTests.Home()
        defer { try? FileManager.default.removeItem(at: home.root) }
        let files = FileManager.default
        let tools = home.root.appending(path: "tools"), used = home.root.appending(path: "launchctl-was-used")
        let job = home.root.appending(path: "Library/LaunchAgents/com.shadowfetchstudio.videoshadows.queue.plist")
        for folder in [tools, job.deletingLastPathComponent()] {
            try files.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        try Data("job".utf8).write(to: job)
        try Data("#!/bin/sh\ntouch '\(used.path)'\n".utf8).write(to: tools.appending(path: "launchctl"))
        try files.setAttributes([.posixPermissions: 0o755], ofItemAtPath: tools.appending(path: "launchctl").path)
        var environment = home.environment
        environment["PATH"] = tools.path + ":" + (environment["PATH"] ?? "/usr/bin:/bin")
        environment["VIDEOSHADOWS_ENGINE_PYTHON"] = LibraryRestoreTests.Home.python.path
        let configuration = try #require(EngineLocator.configuration(environment: environment, app: Self.shipped + ".test"))

        let model = AppModel(engine: EngineClient(configuration: configuration))
        await model.start()
        #expect(await LibraryRestoreTests().settle { model.background != nil })
        #expect(model.background == BackgroundStatus(available: false, enabled: false, legacyActive: false))
        await model.setBackground(false)
        await model.disableLegacyBackground()
        #expect(model.options.destination.hasSuffix("/Downloads/Shadow Studio Test"))
        await model.shutdown()
        #expect(try Data(contentsOf: job) == Data("job".utf8))
        #expect(!files.fileExists(atPath: used.path))
    }
}
