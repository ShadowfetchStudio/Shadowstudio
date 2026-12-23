import Foundation
import StudioTestSupport
import Testing
@testable import ClipShadows
@testable import SnapShadows
@testable import StreamShadows
@testable import VideoShadowsUI
@testable import VoiceShadows
@testable import WireShadows

/// SS-100. The folder each room opens. Only paths are worked out here. No room is opened.
struct AppFolderTests {
    private static let shipped = "studio.shadowfetch.shadowstudio"
    private static let support = URL.applicationSupportDirectory.path
    private static let home = URL(filePath: "/Users/someone", directoryHint: .isDirectory)

    init() { StudioTestSpace.useTestRooms(settings: AppPaths.bundleId) }

    private func folders(_ app: String?, environment: [String: String] = [:],
                         bundle: URL = URL(filePath: "/Applications/Shadow Studio.app"),
                         workingDirectory: URL = URL(filePath: "/nowhere")) throws -> [String: String] {
        let support = URL.applicationSupportDirectory
        let voice = StudioLocations.resolve(environment: environment, bundle: bundle, buildRoot: nil,
                                            workingDirectory: workingDirectory, chosenRuntime: nil, preferStandard: false, app: app)
        let engine = environment.merging(["VIDEOSHADOWS_ENGINE": "/engine"]) { $1 }
        let imports = try #require(EngineLocator.configuration(environment: engine, app: app)).environment
        return [
            "Edit": ProjectLocation.root(environment: environment, bundle: bundle, support: support, app: app).path,
            "Wire": AppPaths.profile(home: environment["WIRESHADOWS_HOME"], support: support, app: app).path,
            "Voice": voice.dataRoot.path,
            "Voice engine": voice.runtimeDir.path,
            "Voice draft": StudioLocations.standardSupportFolder(environment: environment, app: app).path,
            "Import": try #require(imports["VIDEOSHADOWS_HOME"]),
            "Import service": EngineLocator.library(support: support, app: app).path,
            "Capture": MediaStore.defaultFolder(environment: environment, pictures: Self.home.appending(path: "Pictures"), app: app).path,
            "Stream": LocalRecorder.defaultRecordingsDirectory(environment: environment, home: Self.home, app: app).path
        ]
    }

    /// Customers' libraries are in these folders. Changing one of these lines moves a library out of reach.
    @Test func theShippedAppKeepsEveryFolderItHas() throws {
        #expect(try folders(Self.shipped) == [
            "Edit": Self.support + "/Shadowstudio/Edit",
            "Wire": Self.support + "/Shadowstudio/Wire",
            "Voice": Self.support + "/Shadowstudio/Voice/VoiceData",
            "Voice engine": Self.support + "/Shadowstudio/Voice/Runtime",
            "Voice draft": Self.support + "/Shadowstudio/Voice",
            "Import": Self.support + "/Shadowstudio/Imports",
            "Import service": Self.support + "/Shadowstudio/Imports",
            "Capture": "/Users/someone/Pictures/Shadowstudio/Captures",
            "Stream": "/Users/someone/Movies/Shadowstudio/Recordings"
        ])
        #expect(Self.support.hasSuffix("/Library/Application Support"))
        // macOS keeps these per person too.
        #expect(AppPaths.bundleId(home: nil, app: Self.shipped) == "studio.shadowfetch.shadowstudio")
        #expect(KeychainStore.appService(for: Self.shipped) == "studio.shadowfetch.shadowstudio")
        let older = URL(filePath: "/Users/someone/Library/Application Support")
        #expect(AppPaths.legacyProfile(override: nil, support: older).path == "/Users/someone/Library/Application Support/AgentNewsBot")
    }

    /// The test above names the base folders itself. Here the app chooses them, as it does for a customer:
    /// only the identifier is given, and no variable names a folder.
    @Test func theShippedAppStartsFromTheSameBaseFolders() throws {
        let home = NSHomeDirectory(), app = Self.shipped, installed = URL(filePath: "/Applications/Shadow Studio.app")
        let voice = StudioLocations.resolve(environment: [:], bundle: installed, buildRoot: nil, workingDirectory: URL(filePath: "/nowhere"),
                                            chosenRuntime: nil, preferStandard: false, app: app)
        #expect(ProjectLocation.root(environment: [:], bundle: installed, app: app).path == home + "/Library/Application Support/Shadowstudio/Edit")
        #expect(AppPaths.profile(home: nil, app: app).path == home + "/Library/Application Support/Shadowstudio/Wire")
        #expect(AppPaths.legacyProfile(override: nil).path == home + "/Library/Application Support/AgentNewsBot")
        #expect(voice.dataRoot.path == home + "/Library/Application Support/Shadowstudio/Voice/VoiceData")
        #expect(voice.runtimeDir.path == home + "/Library/Application Support/Shadowstudio/Voice/Runtime")
        #expect(StudioLocations.standardSupportFolder(environment: [:], app: app).path == home + "/Library/Application Support/Shadowstudio/Voice")
        #expect(EngineLocator.environment([:], app: app)["VIDEOSHADOWS_HOME"] == home + "/Library/Application Support/Shadowstudio/Imports")
        #expect(MediaStore.defaultFolder(environment: [:], app: app).path == home + "/Pictures/Shadowstudio/Captures")
        #expect(LocalRecorder.defaultRecordingsDirectory(environment: [:], app: app).path == home + "/Movies/Shadowstudio/Recordings")
    }

    @Test(arguments: [nil, "", "studio.shadowfetch.shadowstudio.test", "studio.shadowfetch.shadowstudio2",
                      "com.example.studio.shadowfetch.shadowstudio", "com.example.made-up"])
    func everyOtherCopyHasItsOwnFolders(_ app: String?) throws {
        #expect(try folders(app) == [
            "Edit": Self.support + "/Shadowstudio Test/Edit",
            "Wire": Self.support + "/Shadowstudio Test/Wire",
            "Voice": Self.support + "/Shadowstudio Test/Voice/VoiceData",
            "Voice engine": Self.support + "/Shadowstudio Test/Voice/Runtime",
            "Voice draft": Self.support + "/Shadowstudio Test/Voice",
            "Import": Self.support + "/Shadowstudio Test/Imports",
            "Import service": Self.support + "/Shadowstudio Test/Imports",
            "Capture": "/Users/someone/Pictures/Shadowstudio Test/Captures",
            "Stream": "/Users/someone/Movies/Shadowstudio Test/Recordings"
        ])
    }

    @Test(arguments: ["studio.shadowfetch.shadowstudio", "studio.shadowfetch.shadowstudio.test", nil])
    func aNamedFolderComesFirstInEveryCopy(_ app: String?) throws {
        let found = try folders(app, environment: [
            "CLIPSHADOWS_ROOT": "/named/edit", "WIRESHADOWS_HOME": "/named/wire", "VOICESHADOWS_ROOT": "/named/checkout",
            "VOICESHADOWS_SUPPORT": "/named/voice", "VIDEOSHADOWS_HOME": "/named/imports",
            "SNAPSHADOWS_CAPTURES": "/named/captures", "STREAMSHADOWS_RECORDINGS": "/named/recordings"
        ])
        #expect(found.filter { $0.key != "Import service" } == [
            "Edit": "/named/edit", "Wire": "/named/wire", "Voice": "/named/checkout/VoiceData",
            "Voice engine": "/named/checkout/.runtime", "Voice draft": "/named/voice", "Import": "/named/imports",
            "Capture": "/named/captures", "Stream": "/named/recordings"
        ])
    }

    /// An empty variable names no folder. For Import it used to mean the older VideoShadows app's real library.
    @Test(arguments: ["studio.shadowfetch.shadowstudio", "studio.shadowfetch.shadowstudio.test", nil])
    func anEmptyVariableNamesNoFolder(_ app: String?) throws {
        let names = ["CLIPSHADOWS_ROOT", "WIRESHADOWS_HOME", "VOICESHADOWS_ROOT", "VOICESHADOWS_SUPPORT", "VOICESHADOWS_RUNTIME",
                     "VIDEOSHADOWS_HOME", "SNAPSHADOWS_CAPTURES", "STREAMSHADOWS_RECORDINGS"]
        #expect(try folders(app, environment: Dictionary(uniqueKeysWithValues: names.map { ($0, "") })) == folders(app))
    }

    /// Edit and Voice can use a library beside the program or in the folder it was started from. Those are
    /// the older apps' real libraries, and a private home folder does not hide them.
    @Test func aTestCopyIgnoresTheLibrariesOfACheckout() throws {
        let checkout = StudioTestSpace.root.appending(path: "checkout-\(UUID())", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: checkout) }
        for file in ["ClipData/project.json", "runtime/engine.py"] {
            let url = checkout.appending(path: file)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data("{}".utf8).write(to: url)
        }
        let bundle = checkout.appending(path: "dist/Shadow Studio.app")
        let mine = try folders(Self.shipped, bundle: bundle)
        #expect(mine["Edit"] == checkout.path && mine["Voice"] == checkout.path + "/VoiceData")
        for app in [nil, Self.shipped + ".test"] {
            for (place, start) in [(bundle, URL(filePath: "/nowhere")), (checkout.appending(path: ".build/debug"), checkout)] {
                let other = try folders(app, bundle: place, workingDirectory: start)
                #expect(other["Edit"] == Self.support + "/Shadowstudio Test/Edit")
                #expect(other["Voice"] == Self.support + "/Shadowstudio Test/Voice/VoiceData")
            }
        }
    }

    /// SS-106. The full test run used to list the person's own captures.
    @Test func aTestRunSeesNoneOfThePersonsCaptures() throws {
        let pictures = StudioTestSpace.root.appending(path: "Pictures-\(UUID())", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: pictures) }
        let theirs = pictures.appending(path: "Shadowstudio/Captures")
        try FileManager.default.createDirectory(at: theirs, withIntermediateDirectories: true)
        let name = "Screenshot 2026-12-15 at 03.04.05.png"
        try Data("made up".utf8).write(to: theirs.appending(path: name))
        func seen(by app: String?) -> [String] {
            MediaStore.recentCaptures(in: MediaStore.defaultFolder(environment: [:], pictures: pictures, app: app)).map(\.lastPathComponent)
        }
        #expect(seen(by: Self.shipped) == [name])
        #expect(seen(by: Bundle.main.bundleIdentifier) == [])
    }
}
