import Foundation
import StudioKit
import VideoShadowsCore

/// Finds the engine: the copy embedded in the app bundle, or a development override.
///
/// - `VIDEOSHADOWS_ENGINE`: path to an engine executable (`videoshadows-engine`), started with `--bridge`.
/// - `VIDEOSHADOWS_ENGINE_PYTHON`: path to a Python with the `videoshadows` package; runs `-m videoshadows.bridge`.
public enum EngineLocator {
    public static var bundledEngine: URL? {
        guard let resources = Bundle.main.resourceURL else { return nil }
        let url = resources.appendingPathComponent("engine/videoshadows-engine")
        return FileManager.default.isExecutableFile(atPath: url.path) ? url : nil
    }

    /// The library folder, unless `VIDEOSHADOWS_HOME` names another.
    public static func library(support: URL = .applicationSupportDirectory, app: String? = Bundle.main.bundleIdentifier) -> URL {
        support.appending(path: StudioCopy.folder(app) + "/Imports")
    }

    /// What every engine that this copy starts may open and manage.
    public static func environment(_ inherited: [String: String] = ProcessInfo.processInfo.environment,
                                   app: String? = Bundle.main.bundleIdentifier) -> [String: String] {
        var env = inherited
        // With no folder, or an empty name, the engine would open the older VideoShadows app's library.
        if env["VIDEOSHADOWS_HOME"]?.isEmpty != false {
            env["VIDEOSHADOWS_HOME"] = library(app: app).path
        }
        // Without this the engine leaves the person's background queue alone. Never pass on an inherited value.
        env["VIDEOSHADOWS_LAUNCH_JOBS"] = StudioCopy.isShipped(app) ? "1" : nil
        // The engine chooses the folder in Downloads when a command names none. Never pass on an inherited value.
        env["VIDEOSHADOWS_DOWNLOADS_FOLDER"] = StudioCopy.isShipped(app) ? nil : "Shadow Studio Test"
        // Prepend the app-managed tools folder so the Import engine and yt-dlp find on-demand FFmpeg.
        let managedTools = MediaTools.toolsDirectory(environment: env).path
        let currentPath = env["PATH"] ?? ""
        let pathEntries = currentPath.split(separator: ":").map(String.init)
        if !pathEntries.contains(managedTools) {
            env["PATH"] = currentPath.isEmpty ? managedTools : "\(managedTools):\(currentPath)"
        }
        return env
    }

    public static func configuration(environment: [String: String] = ProcessInfo.processInfo.environment,
                                     app: String? = Bundle.main.bundleIdentifier) -> EngineConfiguration? {
        var env = Self.environment(environment, app: app)
        // Finder-launched apps get a minimal PATH; the engine adds Homebrew and ~/.local/bin itself.
        env["VIDEOSHADOWS_APP"] = "native"
        if let path = environment["VIDEOSHADOWS_ENGINE"], !path.isEmpty {
            return EngineConfiguration(executable: URL(fileURLWithPath: path), arguments: ["--bridge"], environment: env)
        }
        if let python = environment["VIDEOSHADOWS_ENGINE_PYTHON"], !python.isEmpty {
            return EngineConfiguration(executable: URL(fileURLWithPath: python), arguments: ["-m", "videoshadows.bridge"], environment: env)
        }
        guard let engine = bundledEngine else { return nil }
        return EngineConfiguration(executable: engine, arguments: ["--bridge"], environment: env)
    }
}

extension OutputOptions {
    /// A test copy saves beside the shipped app's downloads, never among them.
    func forThisCopy(app: String? = Bundle.main.bundleIdentifier) -> OutputOptions {
        guard !StudioCopy.isShipped(app), destination.hasSuffix("/Downloads/Shadow Studio") else { return self }
        var options = self
        options.destination += " Test"
        return options
    }
}
