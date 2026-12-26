import Foundation

extension StudioCopy {
    /// macOS named suites survive a private HOME. Test launchers can put them alongside their
    /// disposable data instead. Never change the shipped app's identity or its Keychain service.
    package static func preferences(_ name: String, app: String? = Bundle.main.bundleIdentifier,
                                    root: String? = ProcessInfo.processInfo.environment["STUDIO_PREFERENCES_ROOT"]) -> String {
        guard !isShipped(app), let root else { return name }
        precondition(root.hasPrefix("/") && root != "/" && !name.contains("/") && !name.isEmpty &&
                     name != "." && name != "..", "Test preferences require an isolated folder and a simple name")
        return URL(fileURLWithPath: root, isDirectory: true).appendingPathComponent(name).path
    }

    package static var settings: UserDefaults {
        let domain = preferences("studio-synthetic")
        guard domain.hasPrefix("/") else { return .standard }
        guard let store = UserDefaults(suiteName: domain) else {
            preconditionFailure("Unable to open private test preferences")
        }
        return store
    }
}
