import AppKit
import SwiftUI

/// Colors for words. Each reads at 4.5:1 or better on every room's backgrounds. Keep vivid colors for symbols.
package enum StudioInk {
    /// Links and selected text.
    package static let accent = adaptive(light: 0x165CAB, dark: 0x91C4FF)
    /// Success messages.
    package static let healthy = adaptive(light: 0x196844, dark: 0x76DAA5)
    /// Warnings and problems a person can fix.
    package static let warning = adaptive(light: 0x8A4908, dark: 0xF7BD73)
    /// Failures and destructive states.
    package static let danger = adaptive(light: 0xAD2432, dark: 0xFF8C90)
    /// Supporting text that must stay readable at small sizes.
    package static let secondary = adaptive(light: 0x55565D, dark: 0xBDBDC4)

    /// Builds a color that follows the current appearance, with optional Increase Contrast values.
    package static func adaptive(light: UInt32, dark: UInt32, lightContrast: UInt32? = nil, darkContrast: UInt32? = nil) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let rgb: UInt32
            switch appearance.bestMatch(from: [.accessibilityHighContrastDarkAqua, .accessibilityHighContrastAqua, .darkAqua, .aqua]) {
            case .accessibilityHighContrastDarkAqua: rgb = darkContrast ?? dark
            case .accessibilityHighContrastAqua: rgb = lightContrast ?? light
            case .darkAqua: rgb = dark
            default: rgb = light
            }
            return NSColor(
                srgbRed: CGFloat((rgb >> 16) & 0xff) / 255,
                green: CGFloat((rgb >> 8) & 0xff) / 255,
                blue: CGFloat(rgb & 0xff) / 255,
                alpha: 1
            )
        })
    }
}
