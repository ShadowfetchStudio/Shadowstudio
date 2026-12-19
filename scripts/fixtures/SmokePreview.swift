// Launch the actual release build from a new, isolated library. Only close
// the process we started. Never connect to a running editor or a test build.
import AppKit

@main @MainActor
private struct SmokePreview {
    struct Failure: Error, CustomStringConvertible {
        let description: String
        init(_ text: String) { description = text }
    }

    static func main() async {
        do { try await run() }
        catch {
            print("Release smoke failed", error)
            exit(1)
        }
    }

    static func run() async throws {
        guard CommandLine.arguments.count == 3 else {
            throw Failure("Pass the release application and an existing scratch directory.")
        }
        let url = URL(fileURLWithPath: CommandLine.arguments[1]).resolvingSymlinksInPath()
        let base = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
        let id = "studio.shadowfetch.shadowstudio"
        guard let bundle = Bundle(url: url), bundle.bundleIdentifier == id,
              let build = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String,
              bundle.object(forInfoDictionaryKey: "StudioSyntheticPreview") == nil,
              bundle.object(forInfoDictionaryKey: "StudioSyntheticVoice") == nil else {
            throw Failure("Expected a Shadow Studio release application.")
        }
        guard NSRunningApplication.runningApplications(withBundleIdentifier: id).isEmpty else {
            throw Failure("A release copy is already running.")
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
