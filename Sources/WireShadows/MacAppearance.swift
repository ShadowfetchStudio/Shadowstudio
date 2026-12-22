import AppKit
import StudioKit
import SwiftUI

/// The Mac's own light or dark setting. A window's preferred scheme never changes it, so it stays
/// correct after a dark room, and it follows a live change in System Settings.
@MainActor
final class MacAppearance: ObservableObject {
    static let shared = MacAppearance()
    @Published private(set) var scheme: ColorScheme
    private var observation: NSKeyValueObservation?

    private init() {
        let app = NSApplication.shared
        scheme = Self.scheme(of: app.effectiveAppearance)
        observation = app.observe(\.effectiveAppearance) { [weak self] app, _ in
            MainActor.assumeIsolated {
                let next = Self.scheme(of: app.effectiveAppearance)
                if self?.scheme != next { self?.scheme = next }
            }
        }
    }

    private static func scheme(of appearance: NSAppearance) -> ColorScheme {
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? .dark : .light
    }
}

/// "System" always becomes an explicit light or dark. With no preference, SwiftUI keeps the scheme
/// of the previous room for the content while the window follows the Mac.
private struct WireAppearance: ViewModifier {
    @ObservedObject private var settings = SettingsStore.shared
    @ObservedObject private var mac = MacAppearance.shared

    func body(content: Content) -> some View {
        content.labeledContentStyle(ReadableLabeledContent())
            .preferredColorScheme(settings.appearance.colorScheme ?? mac.scheme)
    }
}

extension View {
    /// Use on each Wire window and sheet.
    func wireAppearance() -> some View { modifier(WireAppearance()) }
}
