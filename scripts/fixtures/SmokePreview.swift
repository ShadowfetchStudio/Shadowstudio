// Launch the actual release build from a new, isolated library. Only close
// the process we started. Never connect to a running editor or a test build.
// Its folders are private. Its settings are not: macOS keeps those per account.
import AppKit

#if !SMOKE_PREVIEW_TESTS
@main
#endif
@MainActor
struct SmokePreview {
    struct Failure: Error, CustomStringConvertible {
        let description: String
        init(_ text: String) { description = text }
    }

    static func main() async {
        do {
            guard let account = getpwuid(getuid())?.pointee.pw_dir else { throw Failure("This account has no home folder.") }
            // HOME can name a private folder. macOS keeps settings in the account's own.
            let preferences = URL(fileURLWithPath: String(cString: account)).appending(path: "Library/Preferences")
            try await run(Array(CommandLine.arguments.dropFirst()), id: "studio.shadowfetch.shadowstudio", preferences: preferences)
        } catch {
            print("Release smoke failed", error)
            exit(1)
        }
    }

    /// Whether the account has settings for an app. Looks for the file and never at what is in it.
    static func hasSettings(for id: String, in preferences: URL) throws -> Bool {
        var info = stat()
        if lstat(preferences.appending(path: id + ".plist").path, &info) == 0 { return true }
        guard errno == ENOENT else { throw Failure("Could not tell whether this account has Shadow Studio settings.") }
        return false
    }

    static func run(_ arguments: [String], id: String, preferences: URL) async throws {
        let goOn = "--use-real-settings", paths = arguments.filter { $0 != goOn }
        guard paths.count == 2 else {
            throw Failure("Pass the release application and an existing scratch directory.")
        }
        let url = URL(fileURLWithPath: paths[0]).resolvingSymlinksInPath()
        let base = URL(fileURLWithPath: paths[1], isDirectory: true)
        guard let bundle = Bundle(url: url), bundle.bundleIdentifier == id,
              let build = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String,
              bundle.object(forInfoDictionaryKey: "StudioSyntheticPreview") == nil,
              bundle.object(forInfoDictionaryKey: "StudioSyntheticVoice") == nil else {
            throw Failure("Expected a Shadow Studio release application.")
        }
        guard NSRunningApplication.runningApplications(withBundleIdentifier: id).isEmpty else {
            throw Failure("A release copy is already running.")
        }
        if arguments.contains(goOn) {
            print("Going on with this account's real Shadow Studio settings.")
        } else if try hasSettings(for: id, in: preferences) {
            throw Failure("This account already has Shadow Studio settings. The app would start with them and save its "
                + "window position and menu bar item in them. Use another Mac account, or add \(goOn) to go on.")
        }
        let root = base.appending(path: "smoke-\(UUID().uuidString)", directoryHint: .isDirectory)
        let fm = FileManager.default
        try fm.createDirectory(at: root, withIntermediateDirectories: false)
        print("Evidence in", root.path)
        let home = root.appending(path: "home", directoryHint: .isDirectory)
        let temp = root.appending(path: "tmp", directoryHint: .isDirectory)
        try fm.createDirectory(at: home, withIntermediateDirectories: false)
        try fm.createDirectory(at: temp, withIntermediateDirectories: false)
        let edit = root.appending(path: "edit", directoryHint: .isDirectory)
        let process = Process()
        process.executableURL = bundle.executableURL
        process.currentDirectoryURL = root
        process.arguments = ["-ApplePersistenceIgnoreState", "YES", "-didOfferEngineSetup", "YES", "-didShowWelcome", "YES"]
        process.environment = [
            "PATH": "/usr/bin:/bin:/usr/sbin:/sbin",
            "HOME": home.path, "CFFIXED_USER_HOME": home.path, "TMPDIR": temp.path + "/",
            "CLIPSHADOWS_ROOT": edit.path, "VIDEOSHADOWS_HOME": root.appending(path: "imports").path,
            "WIRESHADOWS_HOME": root.appending(path: "wire").path,
            "VOICESHADOWS_SUPPORT": root.appending(path: "voice").path,
            "STREAMSHADOWS_TEST_DIRECTORY": root.appending(path: "stream").path
        ]
        let start = ContinuousClock.now
        try process.run()
        defer { if process.isRunning { process.terminate() } }
        let projects = edit.appending(path: "ClipData/Projects")
        let media = edit.appending(path: "ClipData/media")
        var launched: NSRunningApplication?
        while process.isRunning && ContinuousClock.now - start < .seconds(30) {
            if let app = NSRunningApplication(processIdentifier: process.processIdentifier),
               app.bundleURL?.resolvingSymlinksInPath().path == url.path, app.bundleIdentifier == id {
                if !app.isHidden { app.hide() }
                if app.isFinishedLaunching, fm.fileExists(atPath: projects.path), fm.fileExists(atPath: media.path) {
                    launched = app
                    break
                }
            }
            try await Task.sleep(for: .milliseconds(50))
        }
        guard let app = launched, process.isRunning,
              try fm.contentsOfDirectory(atPath: projects.path).isEmpty,
              try fm.contentsOfDirectory(atPath: media.path).isEmpty else {
            throw Failure("The release did not finish launching with a fresh Edit library.")
        }
        print("Build", build, "pid", app.processIdentifier, "ready in", ContinuousClock.now - start)
        try await Task.sleep(for: .seconds(5))
        let quit = ContinuousClock.now
        guard !app.isTerminated, app.terminate() else { throw Failure("Release quit unexpectedly or refused to quit.") }
        while process.isRunning && ContinuousClock.now - quit < .seconds(8) {
            try await Task.sleep(for: .milliseconds(50))
        }
        guard !process.isRunning, process.terminationReason == .exit, process.terminationStatus == 0 else {
            throw Failure("Release failed to exit cleanly after Quit.")
        }
        print("Clean launch passed. Quit in", ContinuousClock.now - quit)
    }
}
