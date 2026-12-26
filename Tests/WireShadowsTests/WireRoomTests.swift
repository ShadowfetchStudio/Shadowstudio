import AppKit
import Foundation
import StudioKit
import StudioTestSupport
import SwiftUI
import Testing
@testable import WireShadows

struct WireRoomTests {
    init() { StudioTestSpace.useTestRooms(settings: AppPaths.bundleId) }

    private static let sources = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .appending(path: "../../Sources/WireShadows").standardizedFileURL

    @Test func damagedLibraryPointsToTheAvailableBackupTopicBeforeQuit() {
        let advice = StoryStore.advice(for: StoryStore.Failure.damaged, otherwise: "")
        #expect(advice.contains("In Wire, open Help → Wire Help → \(GuideTopic.backups.rawValue) before quitting"))
        #expect(advice.contains("private copy"))
        #expect(advice.contains("verified backup"))
        #expect(GuideTopic.backups.sections.contains { $0.1.contains("Import Backup") })
    }

    @Test func alertActionsIdentifySavedSearchAndSameTitleMatches() {
        var labels = Set<String>()
        for name in ["Local", "Weather"] {
            let search = AlertSubscription(name: name, version: 1, enabled: true, filters: [:])
            #expect(search.toggleLabel == "Pause alerts for \(name)")
            #expect(search.removeLabel == "Remove saved search \(name)")
            let paused = AlertSubscription(name: name, version: 2, enabled: false, filters: [:])
            #expect(paused.toggleLabel == "Resume alerts for \(name)")
            for seq in [7, 8] {
                let match = AlertMatch(name: name, storyID: "story-\(seq)", title: "Storm update",
                                       seq: seq, revision: 1, current: 1, subscriptionVersion: 1,
                                       unread: true, merged: nil)
                for label in [match.openLabel, match.seenLabel] {
                    #expect(label.contains(name))
                    #expect(label.contains("Storm update"))
                    labels.insert(label)
                }
            }
        }
        #expect(labels.count == 8)
    }

    // MARK: Settings

    /// Voice's side of the shared preferences, as VoiceShadowsApp stores it.
    private struct Voice {
        @AppStorage var appearance: RoomAppearance
        init(_ store: UserDefaults) { _appearance = AppStorage(wrappedValue: .system, "appearance", store: store) }
    }

    @MainActor @Test func wireAndVoiceKeepTheirOwnAppearance() throws {
        let name = StudioTestSpace.suite("studio.wire.tests")
        let store = try #require(UserDefaults(suiteName: name))
        defer { store.removePersistentDomain(forName: name) }
        func wire() -> SettingsStore { SettingsStore(defaults: store, values: store.persistentDomain(forName: name) ?? [:]) }

        Voice(store).appearance = .dark
        let first = wire()
        #expect(first.appearance == .system, "A capitalised value is Voice's")
        first.save()
        #expect(Voice(store).appearance == .dark)

        let second = wire()
        second.appearance = .light
        second.save()
        #expect(Voice(store).appearance == .dark && wire().appearance == .light)

        Voice(store).appearance = .system
        #expect(wire().appearance == .light)
    }

    @MainActor @Test func anEarlierWireChoiceIsKept() {
        let defaults = StudioTestSpace.makeDefaults()
        defaults.set("dark", forKey: "appearance")
        let settings = SettingsStore(defaults: defaults)
        #expect(settings.appearance == .dark)
        settings.save()
        #expect(defaults.string(forKey: "appearance") == "dark", "The old key belongs to Voice now")
        defaults.set("Light", forKey: "appearance")
        #expect(SettingsStore(defaults: defaults).appearance == .dark)
        defaults.set("light", forKey: "appearance")
        #expect(SettingsStore(defaults: defaults).appearance == .dark, "The old key is read only once")
    }

    @MainActor @Test func settingsSurviveARelaunch() {
        let defaults = StudioTestSpace.makeDefaults()
        let settings = SettingsStore(defaults: defaults)
        settings.autoRefresh = false
        settings.refreshMinutes = 45
        settings.weatherCity = "Oslo"
        settings.enabledDesks = [.world, .tech]
        settings.readerSort = .source
        settings.adjustReaderSize(by: 3)
        settings.compactList = true
        settings.notices.through = 12
        settings.save()
        let again = SettingsStore(defaults: defaults)
        #expect(!again.autoRefresh && again.refreshMinutes == 45 && again.weatherCity == "Oslo")
        #expect(again.enabledDesks == [.world, .tech] && again.readerSort == .source)
        #expect(again.readerSize == SettingsStore.defaultReaderSize + 3 && again.compactList)
        #expect(again.notices.through == 12)
    }

    // MARK: Folders and names

    @Test func theOlderLibraryIsFoundWhereAgentNewsBotKeptIt() throws {
        let support = StudioTestSpace.root.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        let old = support.appending(path: "AgentNewsBot")
        try FileManager.default.createDirectory(at: old, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: support) }
        try Data("fixture".utf8).write(to: old.appending(path: "stories.sqlite"))
        for unset in [nil, ""] {
            let found = AppPaths.legacyProfile(override: unset, support: support)
            #expect(FileManager.default.fileExists(atPath: found.appending(path: "stories.sqlite").path))
        }
        let test = AppPaths.legacyProfile(override: "/fixture/run/wire", support: support)
        #expect(test.path == "/fixture/run/AgentNewsBot", "A test profile must not see a real library")
    }

    /// SS-108. A copy without a named folder finds the real library, so it must also check that the real
    /// Agent News Bot is closed and take its real settings into the backup.
    @Test func theOlderAppsNameFollowsItsLibrary() {
        for unset in [nil, ""] { #expect(AppPaths.legacyApp(override: unset) == "ai.shadowfetch.agentnewsbot") }
        let test = AppPaths.legacyApp(override: "/fixture/run/wire")
        #expect(test == AppPaths.bundleId(home: "/fixture/run/wire", app: AppPaths.production) + ".legacy")
        #expect(test.contains(".test."))
        #expect(AppPaths.legacyApp().contains(".test."), "This test run would read the older app's settings")
    }

    /// SS-108. A folder named directly inside Application Support has the real library beside it.
    @Test func aNamedFolderBesideTheRealLibraryGetsItsRealName() throws {
        let base = StudioTestSpace.root.appending(path: "legacy-\(UUID())", directoryHint: .isDirectory)
        let support = base.appending(path: "Application Support"), link = base.appending(path: "Link")
        try FileManager.default.createDirectory(at: support.appending(path: "AgentNewsBot"), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: base) }
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: support)
        for folder in [support.path + "/WireShadows", support.path + "/Other/", support.path + "/x/../Wire", link.path + "/Wire"] {
            #expect(AppPaths.legacyApp(override: folder, support: support) == "ai.shadowfetch.agentnewsbot", "\(folder)")
        }
        // Most Macs treat these two spellings as one folder.
        let other = base.path + "/APPLICATION SUPPORT"
        if FileManager.default.fileExists(atPath: other) {
            #expect(AppPaths.legacyApp(override: other + "/Wire", support: support) == "ai.shadowfetch.agentnewsbot")
        }
        for folder in [support.path + "/Shadowstudio/Wire", base.path + "/Wire"] {
            #expect(AppPaths.legacyApp(override: folder, support: support).hasSuffix(".legacy"), "\(folder)")
        }
    }

    /// macOS keeps preferences per user even when a run has a private home folder. A test that forgot
    /// to name a Wire folder once replaced the installed app's settings with those of its own new library.
    @Test func onlyTheShippedAppOpensItsOwnSettings() {
        let shipped = AppPaths.production
        #expect(AppPaths.bundleId(home: nil, app: shipped) == shipped)
        #expect(AppPaths.bundleId(home: "", app: shipped) == shipped)
        for other in [nil, "", shipped + ".test", "com.apple.dt.xctest.tool", "ai.shadowfetch.wireshadows"] {
            let name = AppPaths.bundleId(home: nil, app: other)
            #expect(name != shipped, "\(other ?? "no identity") reached the installed app's settings")
            #expect(name.contains(".test."), "Older settings are also looked up under a test name")
        }
        #expect(AppPaths.bundleId(home: "/fixture/run/wire", app: shipped) != shipped)
        #expect(AppPaths.bundleId != shipped, "This test run would write to the installed app's settings")
    }

    @Test(arguments: ["th_TH", "ar_SA@numbers=arab", "fa_IR", "ja_JP@calendar=japanese", "en_US"])
    func datedFolderNamesAreTheSameEverywhere(_ region: String) {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: region)
        #expect(ResearchPackage.dateStamp(Date(timeIntervalSince1970: 1_797_933_600), using: formatter) == "2026-12-22")
    }

    /// File markers, the API and folders on disk keep their names. Everything a person reads does not.
    private static let kept = ["#error(", "WireShadows-Library.id", ".WireShadows-Start-", ".WireShadows-Import-",
                               "WireShadows-Import.json", "WireShadows RSS 1", "WireShadows.Updates",
                               "\"app\": \"WireShadows\"", "Application Support/WireShadows/bridge.token",
                               "Application\\\\ Support/WireShadows/bridge.token"]

    @Test func oldProductNamesAreNotShown() throws {
        let old = try NSRegularExpression(pattern: "\"[^\"]*(WireShadows|ClipShadows|SnapShadows|VoiceShadows|StreamShadows|VideoShadows)[^\"]*\"")
        var found: [String] = []
        for file in try FileManager.default.contentsOfDirectory(at: Self.sources, includingPropertiesForKeys: nil)
        where file.pathExtension == "swift" {
            for line in try String(contentsOf: file, encoding: .utf8).components(separatedBy: "\n")
            where old.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) != nil {
                if !Self.kept.contains(where: line.contains) { found.append(file.lastPathComponent + ": " + line.trimmingCharacters(in: .whitespaces)) }
            }
        }
        #expect(found.isEmpty, "\(found.joined(separator: "\n"))")
        #expect(APIContract.appVersion == "1.8.1", "The agent contract keeps its version")
        #expect(UserAgent.current.hasPrefix("ShadowStudio/"))
    }

    // MARK: Shortcuts

    /// Every shortcut in Wire's Keyboard help must exist in Wire's own commands.
    @MainActor @Test func everyListedShortcutHasACommand() throws {
        let code = try ["App.swift", "HandoffView.swift", "ContentView.swift"].map {
            try String(contentsOf: Self.sources.appending(path: $0), encoding: .utf8)
        }.joined(separator: "\n")
        let pattern = try NSRegularExpression(pattern: #"\.keyboardShortcut\("(.)", modifiers: (\[[^\]]*\]|\.\w+)\)"#)
        var bound = Set<String>()
        for match in pattern.matches(in: code, range: NSRange(code.startIndex..., in: code)) {
            let key = String(code[Range(match.range(at: 1), in: code)!]).uppercased()
            let flags = String(code[Range(match.range(at: 2), in: code)!])
            var text = ""
            for (name, symbol) in [("control", "⌃"), ("option", "⌥"), ("shift", "⇧"), ("command", "⌘")] where flags.contains(name) { text += symbol }
            bound.insert(text + key)
        }
        let single: [String: ReaderKeys.Action] = ["J": .next, "K": .previous, "N": .nextUnread, "M": .toggleRead, "S": .toggleSaved, "O": .openOriginal]
        let system: Set<String> = ["⌘,", "⌘Z", "↑", "↓", "Space", "⇧Space"]
        for (title, detail) in GuideTopic.keys.sections where !detail.contains("…") {
            for key in detail.split(separator: " ").map(String.init) where !system.contains(key) {
                if let action = single[key] {
                    #expect(ReaderKeys.action(characters: key.lowercased(), modifiers: [], typing: false, sheet: false) == action)
                } else {
                    #expect(bound.contains(key.replacingOccurrences(of: "−", with: "-")), "\(title) lists \(key), which nothing handles")
                }
            }
        }
        #expect(bound.isSuperset(of: ["⌥⌘I", "⌃⌘I", "⌘/"]))
    }

    // MARK: Weather

    @Test func weatherRoundsAndUsesTheRegionsUnits() {
        func reading(_ region: String, _ value: Double) -> WeatherReading {
            WeatherReading(temperature: value, feelsLike: value, wind: 9.6, high: 74.5, low: -0.4, code: 0,
                           units: WeatherUnits(Locale(identifier: region)))
        }
        let us = reading("en_US", 69.9)
        #expect(us.title("Here") == "Here: 70°F Clear")
        #expect(us.summary == "Feels like 70° · Wind 10 mph · Today 75/0°F")
        #expect(us.change == "70|0|75", "The same form as before, so an update adds no extra story")
        #expect(reading("en_US", 70.1).change == us.change && reading("en_US", 70.6).change != us.change)
        #expect(reading("en_US", -0.6).title("Here") == "Here: -1°F Clear")
        let metric = reading("de_DE", 21.4)
        #expect(metric.title("Hier") == "Hier: 21°C Clear")
        #expect(metric.summary.contains("Wind 10 km/h") && metric.change == "21|0|75|C")
        #expect(metric.units.query.compactMap(\.value) == ["celsius", "kmh", "mm"])
        let uk = WeatherUnits(Locale(identifier: "en_GB"))
        #expect(uk.degrees == "°C" && uk.speed == "mph")
        #expect(us.units.query.compactMap(\.value) == ["fahrenheit", "mph", "inch"])
    }

    // MARK: Library unavailable

    @MainActor private func window(_ view: some View) -> NSWindow {
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 600, height: 420), styleMask: [.titled],
                              backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: VStack { view }.frame(width: 600, height: 420))
        window.contentView?.layoutSubtreeIfNeeded()
        return window
    }

    @MainActor @Test func theUnavailableLibraryPageOpensTheInstructions() async throws {
        let guide = URL(fileURLWithPath: "/tmp/guide.md")
        for newer in [false, true] {
            var opened: [URL] = []
            let window = window(LibraryBlockedPage(newer: newer, instructions: BackupInstructions(guide: guide) { opened.append($0) }))
            defer { window.close() }
            try await Task.sleep(for: .milliseconds(200))
            let key = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber, context: nil,
                characters: "\r", charactersIgnoringModifiers: "\r", isARepeat: false, keyCode: 36))
            _ = window.performKeyEquivalent(with: key)
            // A newer library needs a newer app, not a recovery.
            #expect(opened == (newer ? [] : [guide]))
        }
    }

    // MARK: Local API

    private static func resource(_ name: String) throws -> String {
        try String(contentsOf: sources.appending(path: "../../Resources/" + name), encoding: .utf8)
    }

    @Test func theAPISaysWhichStudioBuildAnswered() throws {
        let file = Self.sources.appending(path: "../../Info.plist").standardizedFileURL
        let info = try #require(try PropertyListSerialization.propertyList(from: Data(contentsOf: file), format: nil) as? [String: Any])
        let answer = APIContract.capabilities(app: info)
        #expect(answer["studio_version"] as? String == info["CFBundleShortVersionString"] as? String)
        #expect(answer["studio_build"] as? String == info["CFBundleVersion"] as? String)
        #expect(answer["app_version"] as? String == "1.8.1", "Existing clients read this")
        #expect(answer["api_version"] as? Int == 1 && answer["contract_version"] as? Int == 1)
        #expect(JSONSerialization.isValidJSONObject(answer))

        let loose = APIContract.capabilities(app: nil)
        #expect(loose["studio_version"] as? String == "development" && loose["studio_build"] as? String == "none")

        for name in ["SKILL.md", "API_CONTRACT.md"] {
            let text = try Self.resource(name)
            for field in ["`studio_version`", "`studio_build`", "`app_version`"] { #expect(text.contains(field), "\(name) \(field)") }
        }
        #expect(try Self.resource("API_CONTRACT.md").contains(APIContract.appVersion))
        #expect(try Self.resource("SKILL.md").contains("\nversion: \(APIContract.appVersion)\n"))
    }

    // MARK: Words that must match the app

    @MainActor @Test func theMarkingNoteMatchesTheDefault() {
        let fresh = SettingsStore(defaults: StudioTestSpace.makeDefaults())
        fresh.beginProfile()
        #expect(fresh.markOnSelection, "New libraries mark a story read when it stays selected")
        #expect(SettingsView.markingNote.hasPrefix(fresh.markOnSelection ? "On for new libraries." : "Off for new libraries."))
        #expect(!SettingsView.markingNote.localizedCaseInsensitiveContains("manual"))

        let restored = SettingsStore(defaults: StudioTestSpace.makeDefaults())
        restored.beginProfile(recovered: true)
        #expect(!restored.markOnSelection, "A restored library keeps its own choice")
    }

    @Test func wireSendsPeopleToImport() throws {
        let old = /(?i)video ?bot/
        // The stored key stays for programs that read the export.
        func words(_ text: String) -> String { text.replacing("\"videobot\"", with: "") }
        for file in try FileManager.default.contentsOfDirectory(at: Self.sources, includingPropertiesForKeys: nil)
        where file.pathExtension == "swift" {
            for line in try String(contentsOf: file, encoding: .utf8).components(separatedBy: "\n") where words(line).contains(old) {
                Issue.record("\(file.lastPathComponent): \(line.trimmingCharacters(in: .whitespaces))")
            }
        }
        for name in Set(GuideTopic.allCases.flatMap { $0.references.map(\.1) }).map({ $0 + ".md" }) + ["SKILL.md"] {
            #expect(!(try Self.resource(name).contains(old)), "\(name)")
        }

        let folder = StudioTestSpace.root.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = StoryStore(path: folder.appending(path: "stories.sqlite"))
        let link = "https://example.org/story"
        let saved = try store.ingest([Article(id: "story", desk: .world, title: "Bridge closes", url: link, source: "Fixture",
            published: Date(), summary: "Traffic uses the old road.", tweet: "", tweetChars: 0, hashtags: [], extra: [:])])
        let package = try ResearchPackage.write(store.researchExport(try #require(saved.first).id), in: folder)
        let files = try FileManager.default.contentsOfDirectory(at: package, includingPropertiesForKeys: nil)
        #expect(files.count == 4)
        for file in files {
            #expect(!words(try String(contentsOf: file, encoding: .utf8)).contains(old), "\(file.lastPathComponent)")
        }
        let research = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: package.appending(path: "research.json"))) as? [String: Any])
        let next = try #require(research["videobot"] as? [String: Any], "The key keeps its name")
        #expect(Set(next.keys) == ["action", "urls", "instructions"])
        #expect(next["action"] as? String == "inspect" && next["urls"] as? [String] == [link])
        let steps = try #require(next["instructions"] as? String)
        #expect(steps.contains("Import") && steps.contains("Inspect"))
        #expect(research["kind"] as? String == "agent-news-bot-research" && research["schema_version"] as? Int == 1)
    }
}
