import Foundation
import Darwin
import StudioKit

enum AppPaths {
    /// The shipped app's identity.
    static let production = StudioCopy.shipped

    static var studioVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    /// Only the shipped app with its own library may use Notification Center. A test profile or a
    /// development copy must never ask for permission or post through the installed app's identity.
    static func mayNotify(app: String? = Bundle.main.bundleIdentifier, settings: String = bundleId) -> Bool {
        app == production && settings == production
    }

    static var bundleId: String {
        bundleId(home: ProcessInfo.processInfo.environment["WIRESHADOWS_HOME"], app: Bundle.main.bundleIdentifier)
    }

    /// Names the settings and Keychain items. macOS keeps both per user, so a private home folder
    /// does not separate them. Only the shipped app may use its own. A test run or a development
    /// copy gets another name even when it sets no folder.
    static func bundleId(home: String?, app: String?) -> String {
        guard let home, !home.isEmpty else {
            return app == production ? production : "ai.shadowfetch.wireshadows.test." + (app ?? "unnamed")
        }
        return "ai.shadowfetch.wireshadows.test." + String(home.utf8.reduce(UInt64(14695981039346656037)) { ($0 ^ UInt64($1)) &* 1099511628211 }, radix: 16)
    }

    /// Looking for an import must never create the destination.
    static var profile: URL { profile() }

    /// Tests pin what the default values give in the shipped app. Callers in the app pass nothing.
    static func profile(home: String? = ProcessInfo.processInfo.environment["WIRESHADOWS_HOME"],
                        support: URL = applicationSupport, app: String? = Bundle.main.bundleIdentifier) -> URL {
        if let home, !home.isEmpty { return URL(fileURLWithPath: home, isDirectory: true).standardizedFileURL }
        return support.appendingPathComponent(StudioCopy.folder(app) + "/Wire", isDirectory: true)
    }

    static var applicationSupport: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    }

    static var legacyProfile: URL { legacyProfile() }

    /// Agent News Bot kept its library directly in Application Support, one level above Wire's folder.
    /// A test profile looks only beside itself, so it never sees a real library. Another test copy may
    /// find the real one: the only thing the app can do with it is read it into a new backup.
    static func legacyProfile(override: String? = ProcessInfo.processInfo.environment["WIRESHADOWS_HOME"],
                              support: URL = applicationSupport) -> URL {
        let folder = override.flatMap { $0.isEmpty ? nil : URL(fileURLWithPath: $0, isDirectory: true) }?
            .standardizedFileURL.deletingLastPathComponent() ?? support
        return folder.appendingPathComponent("AgentNewsBot", isDirectory: true)
    }

    /// The identifier and settings name of the Agent News Bot that `legacyProfile` belongs to. Both follow
    /// the same condition: a real library is never backed up under a made-up name, which would skip the
    /// check that Agent News Bot is closed and leave out its settings.
    static func legacyApp(override: String? = ProcessInfo.processInfo.environment["WIRESHADOWS_HOME"]) -> String {
        guard let override, !override.isEmpty else { return "ai.shadowfetch.agentnewsbot" }
        return bundleId(home: override, app: nil) + ".legacy"
    }

    static var support: URL {
        let url = profile
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        return url
    }

    static var exports: URL {
        let url = support.appendingPathComponent("Exports", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        return url
    }

    static var seenDB: URL { support.appendingPathComponent("seen.sqlite") }
    static var tokenFile: URL { support.appendingPathComponent("bridge.token") }

    static func recoveryIncomplete(in folder: URL) -> Bool {
        ["INCOMPLETE.json", "RECOVERY_INCOMPLETE.json"].contains { marker in
            var info = stat()
            return lstat(folder.appendingPathComponent(marker).path, &info) == 0
        }
    }

    static func prepareDatabase(_ url: URL) throws {
        guard !recoveryIncomplete(in: url.deletingLastPathComponent()) else { throw CocoaError(.fileReadCorruptFile) }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let fd = open(url.path, O_RDWR | O_CREAT | O_NOFOLLOW | O_NONBLOCK, mode_t(0o600))
        guard fd >= 0 else { throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO) }
        defer { close(fd) }
        var info = stat()
        guard fstat(fd, &info) == 0, info.st_mode & S_IFMT == S_IFREG, info.st_nlink == 1,
              info.st_uid == getuid(), fchmod(fd, mode_t(0o600)) == 0 else { throw CocoaError(.fileWriteNoPermission) }
    }
}
