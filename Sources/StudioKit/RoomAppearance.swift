import SwiftUI

/// Edit and Voice use the title in AppStorage. The other rooms store a lowercase code.
/// Keep both forms stable so opening a room never rewrites another room's preference.
package enum RoomAppearance: String, CaseIterable, Sendable {
    case system = "System", light = "Light", dark = "Dark"

    package var code: String { rawValue.lowercased() }

    package init?(code: String) {
        guard let match = Self.allCases.first(where: { $0.code == code }) else { return nil }
        self = match
    }

    package var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    /// The native sidebar gives symbols and headings a faint vibrancy on
    /// inactive lists. Resolve both parts against the current room instead.
    @MainActor
    package static func sidebarLabel(_ title: String, _ symbol: String) -> some View {
        Label {
            Text(title).foregroundStyle(Color(nsColor: .labelColor))
        } icon: {
            Image(systemName: symbol).foregroundStyle(Color(nsColor: .labelColor))
        }
    }

    @MainActor
    package static func picker(_ label: LocalizedStringKey = "Appearance", selection: Binding<Self>) -> some View {
        Picker(label, selection: selection) {
            ForEach(allCases, id: \.self) { Text($0.rawValue).tag($0) }
        }
    }
}
