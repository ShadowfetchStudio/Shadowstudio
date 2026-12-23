import Foundation

/// Which copy of the app is running. macOS keeps a person's folders, settings, Keychain items and
/// launch jobs per account, so a copy built for tests needs its own names for all of them.
package enum StudioCopy {
    /// The shipped app's identifier, as in Info.plist. Compare with this. Never repeat the text.
    package static let shipped = "studio.shadowfetch.shadowstudio"

    /// Only the exact identifier is the shipped app. A `.test` build, an Xcode run and a program
    /// outside an app bundle, which has no identifier, are test copies.
    package static func isShipped(_ app: String? = Bundle.main.bundleIdentifier) -> Bool { app == shipped }

    /// The app's folder inside Application Support, Pictures and Movies.
    package static func folder(_ app: String? = Bundle.main.bundleIdentifier) -> String {
        isShipped(app) ? "Shadowstudio" : "Shadowstudio Test"
    }
}
