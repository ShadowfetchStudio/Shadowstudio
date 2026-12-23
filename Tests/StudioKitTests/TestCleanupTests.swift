import Foundation
import StudioTestSupport
import Testing

/// Tests run on people's own Macs. They must leave nothing in the temporary or preferences folder,
/// and must never open the installed app's libraries or settings.
struct TestCleanupTests {
    /// Foundation's matcher. Swift's own needs two minutes for all test files in a debug build, and
    /// its word boundaries do not end a word at the dot in "shared.appearance".
    private static func has(_ pattern: String, _ text: String) -> Bool {
        text.range(of: pattern, options: .regularExpression) != nil
    }

    private static let folder = #"\.temporaryDirectory\b(?!:)|NSTemporaryDirectory|itemReplacementDirectory|mkd?s?temp\("#
    /// Opens every room, or the settings Wire shares with the app.
    private static let wire = #"\bWorkspace(\(| \{)|\b(NewsDesk|SettingsStore|NewsEngine|AgentBridge|MigrationCoordinator)\(\)"#
        + #"|\b(SettingsStore|NewsEngine|NoticeRouter|SourceHealth)\.shared\b"#
        + #"|\bAppPaths\.(profile|support|exports|seenDB|tokenFile)\b"#
    /// Opens another room's default library, or the folder it lists captures or recordings from.
    private static let room = #"\b(EditDesk|VoiceDesk|ImportDesk|EditorStore|WorkspaceStore|AppDelegate|CaptureDesk)\(\)"#
        + #"|\b(AppModel|Preferences)\(defaults:|\bStreamViewModel\("#
    /// Reads the test runner's own settings, which every project on the Mac shares, or the Keychain.
    /// Import's model starts with `engine:` and has no settings. Capture's must name its settings first.
    /// Removing the settings that a test named itself is fine.
    private static let shared = #"\bAppModel\((?!defaults:|engine:)|\bUserDefaults\??\s*=\s*\.standard\b|\w*[dD]efaults:\s*\.standard\b"#
        + #"|\bUserDefaults(\.standard\b|\(\))(?!\.removePersistentDomain\(forName: (suite|AppPaths\.bundleId)\))"#
        + #"|\b(Preferences|Permissions|Shortcuts|StreamViewModel|BroadcastDesk)\(\)|\bKeychainStore\("#

    /// Problems in one test file: a folder, suite, room or app preferences used without StudioTestSpace.
    private static func problems(in text: String) -> [String] {
        let lines = text.components(separatedBy: "\n")
        var found: [String] = []
        // Any Wire view reads the shared settings. scripts/workflows.sh names its own folders, and its test checks them.
        let showsWire = has(#"import (WireShadows|Shadowstudio)\b"#, text)
        let wireReady = text.contains("StudioTestSpace.useTestRooms(settings: ") || text.contains("STUDIO_WORKFLOW_ROOT")
        // Capture's and Stream's stand-in settings call it.
        let roomsReady = wireReady || ["StudioTestSpace.useTestRooms()", "MemoryPreferences()", "TestStorage.makeDefaults()"]
            .contains(where: text.contains)
        var reported = false
        for (index, line) in lines.enumerated() {
            func report(_ advice: String) { found.append("line \(index + 1): \(advice)") }
            let code = line.trimmingCharacters(in: .whitespaces)
            if code.hasPrefix("//") { continue }
            if code.hasPrefix("#expect(") {
                if has(shared, code) { report("Pass stand-in settings and keys.") }
                continue
            }
            if has(folder, code) {
                report("Use StudioTestSpace.root.")
            }
            for match in code.contains("UserDefaults(suiteName: ") ? code.matches(of: #/UserDefaults\(suiteName: ([^)]*\)?)/#) : [] {
                // The name comes from the helper, here or in the nearest line that sets it.
                let name = match.output.1.replacing(")", with: "")
                let source = code.contains("suiteName: StudioTestSpace.suite(") ? code
                    : lines[..<index].last { $0.contains("\(name) = ") } ?? ""
                if !source.contains("StudioTestSpace.suite(") { report("Name the suite with StudioTestSpace.suite.") }
            }
            if code.contains("setenv(") { report("Set the rooms' folders with StudioTestSpace.useTestRooms.") }
            if has(shared, code) {
                report("Pass stand-in settings and keys.")
            } else if !reported, !wireReady && (has(wire, code) || showsWire && code.contains("NSHosting")) || !roomsReady && has(room, code) {
                report("Call StudioTestSpace.useTestRooms before opening a room.")
                reported = true
            }
            if code.contains(".isolatedPreview()"), !text.contains("StudioTestSpace.removeAtExit(") {
                report("Pass the app's test preferences to StudioTestSpace.removeAtExit.")
            }
        }
        return found
    }

    @Test func everyTestUsesTheSharedFolderAndSuites() throws {
        let tests = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        var checked = 0
        for path in try FileManager.default.subpathsOfDirectory(atPath: tests.path)
        where path.hasSuffix(".swift") && !path.hasPrefix("StudioTestSupport/") && !path.hasSuffix("TestCleanupTests.swift") {
            let found = Self.problems(in: try String(contentsOf: tests.appending(path: path), encoding: .utf8))
            #expect(found.isEmpty, "\(path) \(found.joined(separator: " "))")
            checked += 1
        }
        #expect(checked > 100, "checked \(checked)")
    }

    @Test func theCheckFindsWhatUsedToBeLeftBehind() {
        for bad in [
            #"let root = FileManager.default.temporaryDirectory.appending(path: "package-open-\(UUID())")"#,
            "let root = URL(fileURLWithPath: NSTemporaryDirectory())",
            "let suite = \"vs-draft-\\(UUID())\"\nlet defaults = try #require(UserDefaults(suiteName: suite))",
            #"let defaults = UserDefaults(suiteName: "studio.workflow." + UUID().uuidString)!"#,
            "let model = StreamViewModel.isolatedPreview()",
            #"setenv("WIRESHADOWS_HOME", folder.path, 1)"#,
            "let space = Workspace()\nlet other = Workspace()",
            "return Workspace { BroadcastDesk(model: model) }",
            "let desk = NewsDesk()",
            "let settings = SettingsStore.shared",
            "SettingsStore.shared.appearance = .system",
            "let library = AppPaths.profile.path",
            "@testable import WireShadows\nwindow.contentView = NSHostingView(rootView: ContentView())",
            "let delegate = AppDelegate()",
            "let model = AppModel(defaults: store)",
            "let desk = CaptureDesk()",
            "let model = AppModel()",
            "let shortcuts = Shortcuts()",
            "let prefs = Preferences(defaults: EphemeralPreferences())",
            "let model = StreamViewModel(defaults: defaults, keychain: keys, serverKeychain: keys, browserKeychain: keys)",
            "TestStorage.makeDefaults()\nlet model = StreamViewModel()",
            "TestStorage.makeDefaults()\nlet desk = BroadcastDesk()",
            "let keys = KeychainStore(service: name)",
            "let model = AppModel(capture: capture)",
            "StudioTestSpace.useTestRooms()\nlet model = AppModel(defaults: UserDefaults.standard)",
            "StudioTestSpace.useTestRooms()\nlet model = StreamViewModel(defaults: .standard, keychain: keys)",
            "StudioTestSpace.useTestRooms()\nlet store: UserDefaults = .standard",
            "StudioTestSpace.useTestRooms()\nlet store = UserDefaults()",
            "init(worker: String, defaults: UserDefaults = .standard) {",
            "let editor = EditorStore(root: folder, exportDefaults: .standard)",
            "UserDefaults.standard.set(true, forKey: name)",
            #"UserDefaults.standard.removePersistentDomain(forName: "studio.shadowfetch.shadowstudio")"#,
            "#expect(UserDefaults.standard.bool(forKey: name))",
            "StudioTestSpace.useTestRooms()\nlet desk = NewsDesk()"
        ] { #expect(Self.problems(in: bad).count == 1, "\(bad)") }
        for good in [
            #"let folder = StudioTestSpace.root.appending(path: "x")"#,
            "let suite = StudioTestSpace.suite(\"vs-draft\")\nlet defaults = try #require(UserDefaults(suiteName: suite))",
            #"let defaults = try #require(UserDefaults(suiteName: StudioTestSpace.suite("studio.workflow")))"#,
            "let player = AudioPlayer(temporaryDirectory: folder)",
            "init() { StudioTestSpace.useTestRooms(settings: AppPaths.bundleId) }\nlet space = Workspace()",
            "let settings = SettingsStore(defaults: StudioTestSpace.makeDefaults())",
            "@testable import ClipShadows\nwindow.contentView = NSHostingView(rootView: view)",
            "let model = StreamViewModel.isolatedPreview()\nStudioTestSpace.removeAtExit(model.defaults)",
            "let model = AppModel(defaults: MemoryPreferences())",
            "let model = AppModel(engine: home.client())",
            "let model = AppModel(defaults: MemoryPreferences(), capture: capture)",
            "let store = WorkspaceStore(locations: .standard(support: folder, bundleResources: folder))",
            "UserDefaults.standard.removePersistentDomain(forName: AppPaths.bundleId)",
            "addTeardownBlock { UserDefaults().removePersistentDomain(forName: suite) }",
            "StudioTestSpace.useTestRooms()\nlet delegate = AppDelegate()",
            "StudioTestSpace.useTestRooms()\nlet library = WorkspaceStore()",
            "let defaults = TestStorage.makeDefaults()\nlet model = StreamViewModel(defaults: defaults, keychain: keys)"
        ] { #expect(Self.problems(in: good).isEmpty, "\(good)") }
    }

    @Test func aSuiteKeepsItsFileInTheTestFolder() throws {
        let name = StudioTestSpace.suite("cleanup"), key = "value"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.set(1, forKey: key)
        #expect(defaults.synchronize() && UserDefaults(suiteName: name)?.integer(forKey: key) == 1)
        #expect(defaults.persistentDomain(forName: name)?.keys.elementsEqual([key]) == true)
        #expect(name.hasPrefix(StudioTestSpace.root.path + "/"))
        #expect(FileManager.default.fileExists(atPath: name + ".plist"))
    }

    @Test func onlyFoldersOfStoppedTestsAreRemoved() throws {
        let base = StudioTestSpace.root.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: base) }
        // No process can have the number 99999999. The first two belong to this process and to launchd. The others
        // are someone's own folders, whose names only begin like ours.
        let kept = ["studio-tests-\(getpid())-0A1B2C3D", "studio-tests-1-0A1B2C3D", "studio-tests-notes", "other-99999999-0A1B2C3D",
                    "studio-tests-99999999", "studio-tests-99999999-", "studio-tests-99999999-results", "studio-tests-99999999-0A1B2C3",
                    "studio-tests-99999999-0A1B2C3D4", "studio-tests-99999999-0A1B2C3G", "studio-tests-99999999-0A1B2C3D-notes",
                    "studio-tests-099999999-0A1B2C3D", "studio-tests-+99999999-0A1B2C3D", "studio-tests--99999999-0A1B2C3D"]
        for name in kept + ["studio-tests-99999999-0A1B2C3D"] {
            try FileManager.default.createDirectory(at: base.appending(path: name), withIntermediateDirectories: true)
        }
        let made = StudioTestSpace.makeRoot(in: base)
        #expect(Set(try FileManager.default.contentsOfDirectory(atPath: base.path)) == Set(kept + [made.lastPathComponent]))
    }

    /// The name of the installed app's own preferences must never qualify.
    @Test func onlyTestPreferencesMayBeRemoved() {
        #expect(StudioTestSpace.isTestSuite("studio.preview.1") && StudioTestSpace.isTestSuite("ai.shadowfetch.wireshadows.test.1a2b"))
        for name in ["studio.shadowfetch.shadowstudio", "ai.shadowfetch.wireshadows", "com.apple.finder", ""] {
            #expect(!StudioTestSpace.isTestSuite(name))
        }
    }
}
