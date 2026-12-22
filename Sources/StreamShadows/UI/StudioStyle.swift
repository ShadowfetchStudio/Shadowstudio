import StudioKit
import SwiftUI

/// Shared colors for the studio chrome. Neutral pro grays avoid color casts
/// around the video monitor so light and dark appearances stay color-accurate.
enum StudioStyle {
    // Keep the picture surround neutral. Use the user's macOS accent for
    // native controls and selection washes, with separate text-safe inks.
    static let accent = Color.accentColor
    static let accentInk = StudioInk.accent
    static let startButton = StudioInk.adaptive(light: 0x125FC6, dark: 0x1665CE)
    static let stopButton = StudioInk.adaptive(light: 0xB42334, dark: 0xC53040)
    static let healthyInk = StudioInk.healthy
    static let warningInk = StudioInk.warning
    static let dangerInk = StudioInk.danger
    static let canvas = StudioInk.adaptive(light: 0xF6F6F7, dark: 0x19191B)
    static let surface = StudioInk.adaptive(light: 0xFFFFFF, dark: 0x28282B)
    static let surfaceSubtle = StudioInk.adaptive(light: 0xEFEFF1, dark: 0x212123)
    static let secondaryInk = StudioInk.secondary
    static let border = StudioInk.adaptive(light: 0xDADADD, dark: 0x404044, lightContrast: 0x747479, darkContrast: 0x909097)
    static let monitor = Color(white: 0.045)
}
