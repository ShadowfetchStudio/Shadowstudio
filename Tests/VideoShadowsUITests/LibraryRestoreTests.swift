import Foundation
import StudioTestSupport
import Testing
@testable import VideoShadowsCore
@testable import VideoShadowsUI

/// SS-004. The app, its client and the real engine process, with an intact, a damaged and a missing library.
@MainActor @Suite("Library restore", .serialized)
struct LibraryRestoreTests {
    enum Current: CaseIterable, Sendable { case intact, damaged, missing }

    struct Home {
        let root: URL
        var data: URL { root.appending(path: "data") }
        var live: URL { data.appending(path: "queue.sqlite3") }
        var backup: URL { root.appending(path: "Import Backup.sqlite3") }

        init() throws {
            root = StudioTestSpace.root.appending(path: "restore-\(UUID().uuidString)")
            try FileManager.default.createDirectory(at: data, withIntermediateDirectories: true)
        }

        static let engine = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: "Engine")
        static let python = ProcessInfo.processInfo.environment["STUDIO_PYTHON"].map { URL(fileURLWithPath: $0) }
            ?? engine.appending(path: ".venv/bin/python")

        var environment: [String: String] {
            var env = ProcessInfo.processInfo.environment
            env["HOME"] = root.path
            env["VIDEOSHADOWS_HOME"] = data.path
            env["VIDEOSHADOWS_SKIP_PREFERENCES_MIGRATION"] = "1"
            env["PYTHONPATH"] = Self.engine.path
            env["PYTHONDONTWRITEBYTECODE"] = "1"
            return env
        }

        /// A client for the real engine, or for the same engine with one failure put into it.
        func client(_ arguments: [String] = ["-m", "videoshadows.bridge"]) -> EngineClient {
            EngineClient(configuration: EngineConfiguration(executable: Self.python,
                arguments: arguments, environment: environment, restartDelays: []))
        }

        /// A library with one queued item, and its automatic start turned off so no test uses the network.
        func library(_ path: URL, item: String, site: String = "https://example.org/", preview: String = "", backup: URL? = nil) throws {
            let job = Process()
            job.executableURL = Self.python
            job.environment = environment
            job.arguments = ["-c", """
                import sys
                from videoshadows.models import Candidate, Options
                from videoshadows.storage import Store
                store = Store(sys.argv[1])
                store.add(Candidate(sys.argv[5] + sys.argv[2], title=sys.argv[2], thumbnail=sys.argv[6]), Options(destination=sys.argv[3], retries=0))
                store.set_setting("theme", "dark" if sys.argv[2] == "kept" else "light")
                store.set_setting("auto_run", False)
                if sys.argv[4]:
                    store.backup(sys.argv[4])
                store.close()
                """, path.path, item, root.path, backup?.path ?? "", site, preview]
            try job.run()
            job.waitUntilExit()
            try #require(job.terminationStatus == 0)
        }
    }

    func settle(_ condition: @MainActor () -> Bool) async -> Bool {
        for _ in 0..<400 {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(50))
        }
        return false
    }

    @Test(arguments: Current.allCases)
    func restoredLibraryIsTheOneTheAppOpens(_ current: Current) async throws {
        let home = try Home()
        defer { try? FileManager.default.removeItem(at: home.root) }
        try home.library(home.root.appending(path: "source.sqlite3"), item: "kept", backup: home.backup)
        let damage = Data(repeating: 0x41, count: 9000)
        switch current {
        case .intact: try home.library(home.live, item: "current")
        case .damaged: try damage.write(to: home.live)
        case .missing: break
        }

        let model = AppModel(engine: home.client())
        await model.start()
        #expect(await settle { current == .damaged ? model.libraryProblem != nil : model.hello?.ready == true })
        #expect(model.engineState.isRunning)
        if current == .damaged { #expect(model.statusText == "Library unavailable") }
        await model.useBackup(home.backup)
        #expect(await settle { model.jobs.map(\.title) == ["kept"] && model.theme == "dark" })
        #expect(model.libraryProblem == nil)
        #expect(!model.switchingLibrary)
        await model.shutdown()

        // The next launch opens the same library and has nothing left to finish.
        let relaunched = AppModel(engine: home.client())
        await relaunched.start()
        #expect(await settle { relaunched.jobs.map(\.title) == ["kept"] })
        #expect(relaunched.hello?.replacedLibrary == "")
        await relaunched.shutdown()

        let folders = try FileManager.default.contentsOfDirectory(at: home.data, includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent.hasPrefix("Replaced Library ") }
        #expect(folders.count == 1)
        if current == .damaged, let folder = folders.first {
            #expect(try Data(contentsOf: folder.appending(path: "queue.sqlite3")) == damage)
        }
    }

    @Test func aBackupThatFailsPartWayIsReportedAndLeavesNoFile() async throws {
        let home = try Home()
        defer { try? FileManager.default.removeItem(at: home.root) }
        try home.library(home.live, item: "current")
        let folder = home.root.appending(path: "Backups")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let earlier = folder.appending(path: "Earlier.sqlite3")
        try Data("an earlier backup".utf8).write(to: earlier)
        // The copy is written, then SQLite reports a full disk. No disk is filled.
        let model = AppModel(engine: home.client(["-c", """
            import sqlite3, sys
            class Failing(sqlite3.Connection):
                def backup(self, target, **options):
                    super().backup(target, **options)
                    error = sqlite3.OperationalError("database or disk is full")
                    error.sqlite_errorcode = sqlite3.SQLITE_FULL
                    raise error
            real = sqlite3.connect
            sqlite3.connect = lambda *a, **k: real(*a, factory=Failing, **k)
            from videoshadows.bridge import main
            sys.exit(main())
            """]))
        await model.start()
        #expect(await settle { model.hello?.ready == true })
        await model.backup(to: folder.appending(path: "Import Backup.sqlite3"))
        #expect(model.notices.last?.kind == .error)
        #expect(model.notices.last.map { $0.title + $0.detail }?.contains("enough free space") == true)
        #expect(!model.notices.contains { $0.title == "Backup saved." })
        await model.backup(to: earlier)
        #expect(!model.notices.contains { $0.title == "Backup saved." })
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == ["Earlier.sqlite3"])
        #expect(try Data(contentsOf: earlier) == Data("an earlier backup".utf8))
        await model.shutdown()
    }

    /// With no usable backup, a damaged library must not leave the person stuck.
    @Test func aDamagedLibraryCanBeReplacedByAnEmptyOne() async throws {
        let home = try Home()
        defer { try? FileManager.default.removeItem(at: home.root) }
        let damage = Data(repeating: 0x41, count: 9000)
        try damage.write(to: home.live)
        try Data("not a backup".utf8).write(to: home.backup)
        let model = AppModel(engine: home.client())
        await model.start()
        #expect(await settle { model.canStartEmpty })
        await model.useBackup(home.backup)
        #expect(model.canStartEmpty)
        await model.startWithEmptyLibrary()
        #expect(await settle { model.hello?.ready == true && model.libraryProblem == nil })
        #expect(model.jobs.isEmpty && !model.canStartEmpty)
        let kept = try #require(model.hello?.replacedLibrary)
        #expect(try Data(contentsOf: URL(fileURLWithPath: kept).appending(path: "queue.sqlite3")) == damage)
        #expect(await settle { model.notices.contains { $0.detail.contains(URL(fileURLWithPath: kept).lastPathComponent) } })

        // An open library is never offered this, and a request for it is refused.
        await model.startWithEmptyLibrary()
        #expect(model.notices.last?.kind == .error)
        #expect(model.hello?.ready == true)
        await model.shutdown()
    }

    /// SRE-S7: damage past the header lets the library open. The first action that meets it offers the same choices.
    @Test(arguments: [true, false])
    func damageFoundLaterIsNamedAndCanBeRepaired(byBackup: Bool) async throws {
        let home = try Home()
        defer { try? FileManager.default.removeItem(at: home.root) }
        try home.library(home.live, item: "kept", backup: home.backup)
        let damage = Process()
        damage.executableURL = Home.python
        damage.environment = home.environment
        damage.arguments = ["-c", """
            import sys
            from videoshadows.storage import Store
            store = Store(sys.argv[1])
            job = store.rows()[0]["id"]
            with store.db:
                store.db.executemany("INSERT INTO transcript_segments VALUES(?,?,?,?,?)", [(job, n, n, n + 1, f"line {n} " + "x" * 80) for n in range(3000)])
            store.remove([job])
            store.set_setting("profiles", {})  # The first start would write these; then nothing changes the file.
            store.close()
            data = bytearray(open(sys.argv[1], "rb").read())
            at = len(data) // 2 // 4096 * 4096
            data[at:at + 40960] = b"\\xff" * 40960
            open(sys.argv[1], "wb").write(data)
            """, home.live.path]
        try damage.run()
        damage.waitUntilExit()
        try #require(damage.terminationStatus == 0)
        let bytes = try Data(contentsOf: home.live)
        let model = AppModel(engine: home.client())
        await model.start()
        #expect(await settle { model.removedJobs.count == 1 })
        #expect(model.libraryProblem == nil && !model.canStartEmpty)
        if byBackup { await model.backup(to: home.root.appending(path: "New Backup.sqlite3")) } else { await model.eraseRemoved(undoManager: nil) }
        #expect(await settle { model.canStartEmpty })
        #expect(model.libraryProblem?.hasPrefix("Your Import library is damaged. Restore a backup") == true)
        #expect(model.statusText == "Library unavailable" && !model.canErase)
        for text in model.notices.map({ $0.title + $0.detail }) + model.log.map(\.message) {
            #expect(!text.contains("malformed") && !text.contains("database"), "\(text)")
        }
        #expect(!FileManager.default.fileExists(atPath: home.root.appending(path: "New Backup.sqlite3").path))

        // It still opens when asked, because nothing changed it, and a backup replaces it.
        await model.reopenLibrary()
        #expect(await settle { model.libraryProblem == nil && model.removedJobs.count == 1 })
        await model.useBackup(home.backup)
        #expect(await settle { model.jobs.map(\.title) == ["kept"] })
        let kept = try #require(model.hello?.replacedLibrary)
        #expect(try Data(contentsOf: URL(fileURLWithPath: kept).appending(path: "queue.sqlite3")) == bytes)
        await model.shutdown()
    }

    @Test func aBadBackupKeepsTheOpenLibrary() async throws {
        let home = try Home()
        defer { try? FileManager.default.removeItem(at: home.root) }
        try home.library(home.live, item: "current")
        try Data("not a backup".utf8).write(to: home.backup)
        let model = AppModel(engine: home.client())
        await model.start()
        #expect(await settle { model.jobs.map(\.title) == ["current"] })
        let process = await model.engine?.processIdentifier
        await model.useBackup(home.backup)
        #expect(model.notices.last?.kind == .error)
        #expect(await model.engine?.processIdentifier == process)
        #expect(model.jobs.map(\.title) == ["current"])
        await model.shutdown()
    }
}
