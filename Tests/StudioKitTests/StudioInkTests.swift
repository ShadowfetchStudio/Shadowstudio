import AppKit
import StudioKit
import SwiftUI
import Testing

/// Every shared ink must read at 4.5:1 on the backgrounds the rooms place it on.
@MainActor @Test func sharedInksReadOnEveryRoomBackground() throws {
    func rgb(_ color: NSColor) throws -> [Double] {
        let color = try #require(color.usingColorSpace(.sRGB))
        return [color.redComponent, color.greenComponent, color.blueComponent, color.alphaComponent].map(Double.init)
    }
    func over(_ top: [Double], _ base: [Double]) -> [Double] {
        (0..<3).map { top[$0] * top[3] + base[$0] * (1 - top[3]) } + [1]
    }
    func luminance(_ c: [Double]) -> Double {
        let l = c.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
        return 0.2126 * l[0] + 0.7152 * l[1] + 0.0722 * l[2]
    }
    func ratio(_ a: [Double], _ b: [Double]) -> Double {
        let x = luminance(a), y = luminance(b)
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }
    // Fixed values: Stream's canvas, surface and subtle surface; Wire's paper and cards; the light window gray.
    let fixed: [Bool: [UInt32]] = [
        false: [0xF6F6F7, 0xFFFFFF, 0xEFEFF1, 0xFCFBF8, 0xECECEC],
        true: [0x19191B, 0x28282B, 0x212123, 0x1D1E21, 0x2C2C2E]
    ]
    let inks: [(String, Color)] = [("accent", StudioInk.accent), ("healthy", StudioInk.healthy), ("warning", StudioInk.warning),
                                   ("danger", StudioInk.danger), ("secondary", StudioInk.secondary)]
    for name: NSAppearance.Name in [.aqua, .darkAqua, .accessibilityHighContrastAqua, .accessibilityHighContrastDarkAqua] {
        let appearance = try #require(NSAppearance(named: name))
        let dark = name == .darkAqua || name == .accessibilityHighContrastDarkAqua
        var failure: (any Error)?
        appearance.performAsCurrentDrawingAppearance {
            do {
                let plain = try fixed[dark]!.map { hex in
                    [Double(hex >> 16 & 0xff) / 255, Double(hex >> 8 & 0xff) / 255, Double(hex & 0xff) / 255, 1]
                } + [NSColor.windowBackgroundColor, .controlBackgroundColor, .textBackgroundColor].map(rgb)
                // Capture's grouped rows, and the orange wash behind problem messages.
                let group = try rgb(.quaternaryLabelColor.withAlphaComponent(NSColor.quaternaryLabelColor.usingColorSpace(.sRGB)!.alphaComponent * 0.45))
                let wash = try rgb(.systemOrange.withAlphaComponent(0.12))
                for (label, ink) in inks {
                    let text = try rgb(NSColor(ink))
                    for base in plain {
                        #expect(ratio(text, base) >= 4.5, "\(label) in \(name.rawValue) on \(base)")
                        if label == "secondary" {
                            #expect(ratio(text, over(group, base)) >= 4.5, "\(label) in \(name.rawValue) on a group over \(base)")
                        }
                        if label == "warning" {
                            #expect(ratio(text, over(wash, base)) >= 4.5, "\(label) in \(name.rawValue) on an orange wash over \(base)")
                        }
                    }
                }
            } catch { failure = error }
        }
        if let failure { throw failure }
    }
}
