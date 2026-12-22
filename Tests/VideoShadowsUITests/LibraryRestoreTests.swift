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

        func client() -> EngineClient {
            EngineClient(configuration: EngineConfiguration(executable: Self.python,
                arguments: ["-m", "videoshadows.bridge"], environment: environment, restartDelays: []))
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
