import Foundation
import SQLite3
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

    // MARK: Newer and missing libraries

    private func folder() throws -> URL {
        let root = URL(fileURLWithPath: StudioTestSpace.root.resolvingSymlinksInPath().path).appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        return root
    }

    private func execute(_ sql: String, on file: URL) throws {
        var db: OpaquePointer?
        defer { sqlite3_close(db) }
        try #require(sqlite3_open(file.path, &db) == SQLITE_OK)
        try #require(sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK)
    }

    private func library(in home: URL) throws {
        try MigrationCoordinator(destination: home).startFresh()
        _ = try StoryStore(path: home.appending(path: "stories.sqlite")).ingest([article("Bridge closes")])
        _ = FreshnessStore(path: home.appending(path: "seen.sqlite")).markBatch([("story", "https://example.org/story", "Bridge closes", "world")])
    }

    private func contents(_ folder: URL) throws -> [String: Data] {
        try Dictionary(uniqueKeysWithValues: FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .map { ($0.lastPathComponent, try Data(contentsOf: $0)) })
    }

    private func failure(_ work: () async throws -> Void) async -> MigrationCoordinator.Failure? {
        do { try await work(); return nil } catch { return error as? MigrationCoordinator.Failure }
    }

    @Test(arguments: LibraryVersion.files)
    func aNewerLibraryIsRefusedAndLeftAsItWas(_ name: String) throws {
        let root = try folder(), home = root.appending(path: "Wire"), file = home.appending(path: name)
        defer { try? FileManager.default.removeItem(at: root) }
        try library(in: home)
        // Another journal mode, a table this app does not know, and a loose permission: all must survive.
        try execute("PRAGMA journal_mode=DELETE; CREATE TABLE future(a); PRAGMA user_version=\(LibraryVersion.current + 1)", on: file)
        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: file.path)
        let before = try contents(home)
        #expect(throws: MigrationCoordinator.Failure.newer) { try MigrationCoordinator(destination: home).existingProfile() }
        switch name {
        case "stories.sqlite":
            let store = StoryStore(path: file)
            #expect(throws: StoryStore.Failure.newer) { try store.withDB(readOnly: true) { _ in } }
            #expect(throws: StoryStore.Failure.newer) { try store.ingest([article("New")]) }
            #expect(StoryStore.advice(for: StoryStore.Failure.newer, otherwise: "") == LibraryVersion.advice)
        case "seen.sqlite":
            #expect(!FreshnessStore(path: file).markBatch([("a", "https://example.org/a", "A", "world")]))
        default:
            #expect(throws: (any Error).self) { try SourceHealth(path: file).list() }
        }
        #expect(try contents(home) == before)
        #expect(try FileManager.default.attributesOfItem(atPath: file.path)[.posixPermissions] as? Int == 0o644)
        #expect(LibraryVersion.advice.contains("Update the app"))
    }

    /// The newer app may have stopped before its log was merged, or may upgrade the library while this one is open.
    @Test func aVersionStillInTheLogCounts() throws {
        let root = try folder(), home = root.appending(path: "Wire"), file = home.appending(path: "stories.sqlite")
        defer { try? FileManager.default.removeItem(at: root) }
        try library(in: home)
        let open = StoryStore(path: file)
        _ = try open.ingest([article("Bridge closes")])
        var db: OpaquePointer?
        defer { sqlite3_close(db) }
        try #require(sqlite3_open(file.path, &db) == SQLITE_OK)
        try #require(sqlite3_exec(db, "PRAGMA wal_autocheckpoint=0; PRAGMA user_version=2", nil, nil, nil) == SQLITE_OK)
        let header = try Data(contentsOf: file)[60..<64]
        #expect(header.last == UInt8(LibraryVersion.current), "The file itself still has the old number")
        #expect(LibraryVersion.isNewer(file))
        #expect(throws: StoryStore.Failure.newer) { try open.ingest([article("Later")]) }
    }

    @Test func aLibraryWithoutAVersionOpensAndGetsOne() throws {
        let root = try folder(), home = root.appending(path: "Wire"), file = home.appending(path: "stories.sqlite")
        defer { try? FileManager.default.removeItem(at: root) }
        try library(in: home)
        for name in LibraryVersion.files where FileManager.default.fileExists(atPath: home.appending(path: name).path) {
            try execute("PRAGMA user_version=0", on: home.appending(path: name))
        }
        #expect(try MigrationCoordinator(destination: home).existingProfile())
        let store = StoryStore(path: file)
        let rows = try store.withDB { db in try store.run(db, "SELECT count(*) FROM stories") + store.run(db, "PRAGMA user_version") }
        #expect(rows == [["1"], ["\(LibraryVersion.current)"]])
    }

    @Test(.enabled(if: python != nil))
    func backupAndImportRefuseANewerLibrary() async throws {
        let root = try folder(), home = root.appending(path: "Wire")
        defer { try? FileManager.default.removeItem(at: root) }
        let engine = try engine(in: root)
        try library(in: home)
        let source = MigrationCoordinator(destination: home, engine: engine)
        let fresh = MigrationCoordinator(destination: root.appending(path: "New"), engine: engine)
        // A backup without a version, as made before this release, is still good.
        try execute("PRAGMA user_version=0", on: home.appending(path: "stories.sqlite"))
        let archive = root.appending(path: "Backup")
        let made = try await source.backupResearch(to: archive)
        #expect(try await fresh.review(archive).digest == made.digest)

        // A backup made later, by its data and by its own format.
        try execute("CREATE TABLE future(a); PRAGMA user_version=2", on: archive.appending(path: "stories.sqlite"))
        #expect(await failure { _ = try await fresh.review(archive) } == .newerBackup)
        let second = root.appending(path: "Second")
        _ = try await source.backupResearch(to: second)
        let manifest = second.appending(path: "manifest.json")
        try String(contentsOf: manifest, encoding: .utf8).replacingOccurrences(of: "\"version\": 1", with: "\"version\": 2")
            .write(to: manifest, atomically: true, encoding: .utf8)
        #expect(await failure { _ = try await fresh.review(second) } == .newerBackup)
        #expect(await failure { try await fresh.activate(archive, reviewed: made, snapshots: "", importSettings: false) } == .newerBackup)
        #expect(try !fresh.existingProfile())

        try execute("PRAGMA user_version=2", on: home.appending(path: "stories.sqlite"))
        let before = try contents(home), target = root.appending(path: "Third")
        #expect(await failure { _ = try await source.backupResearch(to: target) } == .newer)
        #expect(await failure { _ = try await fresh.backupApplication(home: home, preferences: Data(), archive: target, writersStopped: true) } == .newer)
        let status = try terminal(["maintenance.py", "storage-status", "--home", home.path])
        #expect(status.code == 1 && status.text.contains("newer version of Shadow Studio"), "\(status.text)")
        #expect(try contents(home) == before)
        #expect(!FileManager.default.fileExists(atPath: target.path))
    }

    @Test(.enabled(if: python != nil))
    func aBackupWithoutALibrarySaysSo() async throws {
        let root = try folder()
        defer { try? FileManager.default.removeItem(at: root) }
        let engine = try engine(in: root), target = root.appending(path: "Backup"), preferences = root.appending(path: "preferences.plist")
        try Data().write(to: preferences)
        let empty = root.appending(path: "Empty"), absent = root.appending(path: "Absent")
        try FileManager.default.createDirectory(at: empty, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let coordinator = MigrationCoordinator(destination: absent, engine: engine)
        #expect(await failure { _ = try await coordinator.backupResearch(to: target) } == .missing)
        #expect(await failure { _ = try await MigrationCoordinator(destination: empty, engine: engine).backupResearch(to: target) } == .missing)
        #expect(MigrationCoordinator.Failure.missing.errorDescription?.contains("no library to back up") == true)
        for home in [empty, absent] {
            #expect(await failure { _ = try await coordinator.backupApplication(home: home, preferences: Data(), archive: target, writersStopped: true) } == .missing)
            for command in [["application_recovery.py", "backup-application", "--platform", "macos", "--writers-stopped", "--no-exports", "--config", preferences.path],
                            ["recovery.py", "backup"]] {
                let result = try terminal(command + ["--home", home.path, "--destination", target.path])
                #expect(result.code == 1 && result.text.contains("There is no library in the selected home"), "\(result.text)")
            }
        }
        #expect(!FileManager.default.fileExists(atPath: target.path))
    }

    /// A helper as the recovery guide runs it.
    private func terminal(_ arguments: [String]) throws -> (code: Int32, text: String) {
        let process = Process(), pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: try #require(Self.python))
        process.arguments = ["-I", "-B", "-S", Self.project.appending(path: "Resources/" + arguments[0]).path] + arguments.dropFirst()
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(decoding: data, as: UTF8.self))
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
