import Foundation
import StudioTestSupport
import Testing
@testable import WireShadows

/// A real backup and restore through the helpers that ship in the app.
struct WireBackupTests {
    private static let project = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .appending(path: "../..").standardizedFileURL

    /// A Python for the engine's own source. The packaged engine carries its own.
    private static let python: String? = {
        let env = ProcessInfo.processInfo.environment
        let choices = [env["STUDIO_PYTHON"], project.appending(path: "Engine/.venv/bin/python").path,
                       "/opt/homebrew/bin/python3", "/usr/local/bin/python3"].compactMap { $0 }
        return choices.first { path in
            guard FileManager.default.isExecutableFile(atPath: path) else { return false }
            let check = Process()
            check.executableURL = URL(fileURLWithPath: path)
            check.arguments = ["-I", "-B", "-c", "import sys; sys.exit(sys.version_info < (3, 10))"]
            guard (try? check.run()) != nil else { return false }
            check.waitUntilExit()
            return check.terminationStatus == 0
        }
    }()

    /// `STUDIO_WIRE_ENGINE` runs the same test with a packaged engine.
    private func engine(in folder: URL) throws -> URL {
        if let packaged = ProcessInfo.processInfo.environment["STUDIO_WIRE_ENGINE"] { return URL(fileURLWithPath: packaged) }
        let file = folder.appending(path: "videoshadows-engine")
        let source = Self.project.appending(path: "Engine").path
        try Data("#!/bin/sh\nPYTHONPATH='\(source)' exec '\(try #require(Self.python))' -B -m videoshadows.enginehost \"$@\"\n".utf8).write(to: file)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: file.path)
        return file
    }

    private func article(_ title: String) -> Article {
        Article(id: "story", desk: .world, title: title, url: "https://example.org/story", source: "Fixture",
                published: Date(), summary: "Kept through a restore", tweet: "", tweetChars: 0, hashtags: [], extra: [:])
    }

    @Test(.enabled(if: python != nil || ProcessInfo.processInfo.environment["STUDIO_WIRE_ENGINE"] != nil))
    func backupAndRestoreUseTheBundledEngine() async throws {
        let root = URL(fileURLWithPath: StudioTestSpace.root.resolvingSymlinksInPath().path).appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        defer { try? FileManager.default.removeItem(at: root) }
        // No Python helper path: only the engine can do this work.
        let missing = root.appending(path: "no-helper.py")
        let home = root.appending(path: "Wire")
        let engine = try engine(in: root)
        let source = MigrationCoordinator(destination: home, helper: missing, engine: engine)
        try source.startFresh()
        let journal = StoryStore(path: home.appending(path: "stories.sqlite"))
        _ = try journal.ingest([article("Bridge closes")])
        _ = FreshnessStore(path: home.appending(path: "seen.sqlite")).markBatch([("story", "https://example.org/story", "Bridge closes", "world")])

        let archive = root.appending(path: "Backup")
        let made = try await source.backupResearch(to: archive)
        #expect(made.counts["stories"] == 1 && made.kind == "research")

        let restored = root.appending(path: "Restored")
        let target = MigrationCoordinator(destination: restored, helper: missing, engine: engine)
        let review = try await target.review(archive)
        #expect(review.digest == made.digest)
        try await target.activate(archive, reviewed: review, snapshots: "", importSettings: false)
        let titles = try StoryStore(path: restored.appending(path: "stories.sqlite")).withDB(readOnly: true) { db in
            try journal.run(db, "SELECT json_extract(payload,'$.title') FROM stories")
        }
        #expect(titles == [["Bridge closes"]])
        #expect(try target.existingProfile())
    }

    @Test(.enabled(if: python != nil))
    func anApplicationBackupKeepsWiresAppearance() async throws {
        let root = URL(fileURLWithPath: StudioTestSpace.root.resolvingSymlinksInPath().path).appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        defer { try? FileManager.default.removeItem(at: root) }
        let engine = try engine(in: root)
        let home = root.appending(path: "Old")
        try MigrationCoordinator(destination: home, engine: engine).startFresh()
        _ = try StoryStore(path: home.appending(path: "stories.sqlite")).ingest([article("Bridge closes")])
        _ = FreshnessStore(path: home.appending(path: "seen.sqlite")).markBatch([("story", "https://example.org/story", "Bridge closes", "world")])
        let coordinator = MigrationCoordinator(destination: root.appending(path: "New"), engine: engine)
        for (index, (saved, expected)) in [(["wireAppearance": "dark", "appearance": "Light"], "dark"),
                                           (["appearance": "light"], "light")].enumerated() {
            let plist = try PropertyListSerialization.data(fromPropertyList: saved, format: .binary, options: 0)
            let info = try await coordinator.backupApplication(home: home, preferences: plist,
                archive: root.appending(path: "Backup\(index)"), writersStopped: true)
            #expect(info.values?.appearance == expected)
        }
    }

    @Test func withoutAnyHelperTheMessageSaysWhatToDo() async throws {
        let root = StudioTestSpace.root.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        defer { try? FileManager.default.removeItem(at: root) }
        let coordinator = MigrationCoordinator(destination: root.appending(path: "Wire"), python: "/nonexistent/python3",
                                               engine: root.appending(path: "missing"))
        do {
            _ = try await coordinator.review(root.appending(path: "Backup"))
            Issue.record("Review ran without a helper")
        } catch let failure as MigrationCoordinator.Failure {
            #expect(failure.errorDescription?.contains("Reinstall Shadow Studio") == true)
        }
    }

    /// The packager only includes modules that the engine names.
    @Test func theEngineNamesEveryModuleTheHelpersUse() throws {
        let host = try String(contentsOf: Self.project.appending(path: "Engine/videoshadows/enginehost.py"), encoding: .utf8)
        let named = Set(host.components(separatedBy: "\n").filter { $0.hasPrefix("    import ") }
            .flatMap { $0.components(separatedBy: "#")[0].dropFirst(11).split(separator: ",") }
            .map { $0.trimmingCharacters(in: .whitespaces) })
        for file in ["migrate.py", "application_recovery.py", "recovery.py"] {
            let text = try String(contentsOf: Self.project.appending(path: "Resources/" + file), encoding: .utf8)
            for line in text.components(separatedBy: "\n") where line.hasPrefix("import ") || line.hasPrefix("from ") {
                let module = String(line.split(separator: " ")[1])
                #expect(named.contains(module) || ["__future__", "sys"].contains(module), "\(file) uses \(module)")
            }
        }
    }
}
