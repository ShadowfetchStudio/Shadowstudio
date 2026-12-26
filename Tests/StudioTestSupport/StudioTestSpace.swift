import Foundation
import Synchronization

/// The only place tests write. Everything here is removed when the test process ends, whether its
/// tests passed or failed. Most tests also remove their own files sooner.
package enum StudioTestSpace {
    private struct Leftovers { var folders: [URL] = [], suites: Set<String> = [] }
    private static let leftovers = Mutex(Leftovers())
    private static let watchingExit: Void = { atexit { StudioTestSpace.cleanUp() } }()
    private static let prefix = "studio-tests-"

    /// This process's own folder. XCTest can reset TMPDIR, so a Mac with little space can name
    /// another volume for media fixtures.
    package static let root: URL = {
        let env = ProcessInfo.processInfo.environment
        for key in ["STUDIO_TEST_ROOT", "CS_TEST_ROOT"] {
            if let path = env[key], path.hasPrefix("/") {
                return makeRoot(in: URL(fileURLWithPath: path, isDirectory: true).standardizedFileURL)
            }
        }
        return makeRoot(in: FileManager.default.temporaryDirectory)
    }()

    /// A new folder for this process. Also removes the folder of an earlier test process that was
    /// stopped before it could do so.
    package static func makeRoot(in base: URL) -> URL {
        _ = watchingExit
        for name in (try? FileManager.default.contentsOfDirectory(atPath: base.path)) ?? [] where name.hasPrefix(prefix) {
            guard let owner = owner(of: name), owner > 0,
                  kill(owner, 0) == -1, errno == ESRCH else { continue }
            try? FileManager.default.removeItem(at: base.appending(path: name))
        }
        let root = base.appending(path: "\(prefix)\(getpid())-\(UUID().uuidString.prefix(8))", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        leftovers.withLock { $0.folders.append(root) }
        return root
    }

    /// The process that made a folder, if the whole name has the form that `makeRoot` gives. Any other folder is someone's own.
    private static func owner(of name: String) -> pid_t? {
        let parts = name.dropFirst(prefix.count).split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 2, let owner = pid_t(parts[0]), String(owner) == parts[0],
              parts[1].count == 8, parts[1].allSatisfy("0123456789ABCDEF".contains) else { return nil }
        return owner
    }

    /// A name for `UserDefaults(suiteName:)`. A full path keeps the file in `root`. A plain name puts
    /// it in ~/Library/Preferences, where removing the domain leaves an empty file behind.
    package static func suite(_ name: String) -> String {
        root.appending(path: "\(name)-\(UUID().uuidString)", directoryHint: .notDirectory).path
    }

    /// The two kinds of test preferences that the app itself names. Nothing else in
    /// ~/Library/Preferences may be removed. It belongs to the person using this Mac.
    package static func isTestSuite(_ name: String) -> Bool {
        name.hasPrefix("ai.shadowfetch.wireshadows.test.") || name.hasPrefix("studio.preview.")
    }

    package static func removeAtExit(suite name: String) {
        // Private domains live in the caller's disposable folder. Never touch account files for them.
        guard ProcessInfo.processInfo.environment["STUDIO_PREFERENCES_ROOT"] == nil,
              isTestSuite(name) else { return }
        _ = watchingExit
        leftovers.withLock { _ = $0.suites.insert(name) }
    }

    /// The same, for preferences whose name the app keeps to itself.
    package static func removeAtExit(_ defaults: UserDefaults) {
        guard let field = class_getInstanceVariable(UserDefaults.self, "_identifier_"),
              let name = object_getIvar(defaults, field) as? String else { return }
        removeAtExit(suite: name)
    }

    /// The folders and settings that rooms open when nothing names others are the person's own. Call
    /// this before the first `Workspace`, `NewsDesk` or Wire view. Wire picks its settings once per
    /// process, so every suite that has one calls this, and the order of suites makes no difference.
    /// `settings` is `AppPaths.bundleId`, read after the folders are set.
    @discardableResult
    package static func useTestRooms(settings: @autoclosure () -> String) -> URL {
        let folder = rooms, name = settings()
        // Stop here. Wire's first launch would replace the installed app's settings.
        precondition(isTestSuite(name), "A test must not open the installed app's settings: \(name)")
        removeAtExit(suite: name)
        return folder
    }

    /// The same, for tests that never open Wire.
    @discardableResult
    package static func useTestRooms() -> URL { rooms }

    private static let rooms: URL = {
        let made = root.appending(path: "rooms", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: made, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let folder = made.standardizedFileURL
        for (key, name) in ["CLIPSHADOWS_ROOT": "edit", "WIRESHADOWS_HOME": "wire", "VOICESHADOWS_ROOT": "voice",
                            "VOICESHADOWS_SUPPORT": "voice", "VIDEOSHADOWS_HOME": "download",
                            "SNAPSHADOWS_CAPTURES": "captures", "STREAMSHADOWS_RECORDINGS": "recordings"] {
            setenv(key, folder.appending(path: name).path, 1)
        }
        return folder
    }()

    private static func cleanUp() {
        let (folders, suites) = leftovers.withLock { ($0.folders, $0.suites) }
        remove(suites)
        for folder in folders { try? FileManager.default.removeItem(at: folder) }
    }

    /// macOS writes preferences a few seconds late and would bring back a file removed before that.
    /// Empty each domain, wait until its empty file is written, then remove the file.
    private static func remove(_ suites: Set<String>) {
        guard let home = getpwuid(getuid())?.pointee.pw_dir else { return }
        var waiting: [String] = []
        for name in suites {
            let file = String(cString: home) + "/Library/Preferences/\(name).plist"
            guard let defaults = UserDefaults(suiteName: name) else { continue }
            guard defaults.persistentDomain(forName: name)?.isEmpty == false || access(file, F_OK) == 0 else { continue }
            defaults.removePersistentDomain(forName: name)
            defaults.synchronize()
            waiting.append(file)
        }
        let limit = ContinuousClock.now + .seconds(15)
        while !waiting.isEmpty {
            let late = ContinuousClock.now >= limit
            waiting.removeAll { file in
                let saved = NSDictionary(contentsOfFile: file)
                guard saved?.count == 0 || late else { return false }
                unlink(file)
                return true
            }
            if !waiting.isEmpty { usleep(50_000) }
        }
    }
}
