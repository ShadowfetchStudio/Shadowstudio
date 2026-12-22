import StudioKit
import SwiftUI
import AppKit

extension SettingsStore {
    var readingDesign: Font.Design { systemTypeface ? .default : .serif }
    var readingFont: Font { .system(size: CGFloat(readerSize), design: readingDesign) }
}

enum Theme {
    private static func dynamic(light: NSColor, dark: NSColor) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
        })
    }

    // Restrict tinted paper to the reading surface. Lists and controls use AppKit materials.
    static let paper = dynamic(
        light: NSColor(srgbRed: 0.988, green: 0.984, blue: 0.973, alpha: 1),
        dark: NSColor(srgbRed: 0.113, green: 0.118, blue: 0.129, alpha: 1)
    )
    static let bgCard = dynamic(
        light: NSColor(srgbRed: 1.000, green: 1.000, blue: 1.000, alpha: 1),
        dark: NSColor(srgbRed: 0.173, green: 0.173, blue: 0.180, alpha: 1)
    )
    static let stroke = dynamic(
        light: NSColor.black.withAlphaComponent(0.08),
        dark: NSColor.white.withAlphaComponent(0.09)
    )
    static let textMed = dynamic(
        light: NSColor(srgbRed: 0.330, green: 0.345, blue: 0.370, alpha: 1),
        dark: NSColor(srgbRed: 0.735, green: 0.750, blue: 0.775, alpha: 1)
    )
    static let textLow = textMed
    static let accent = Color.accentColor
    static let gold = accent
    static let aqua = dynamic(
        light: NSColor(srgbRed: 0.000, green: 0.443, blue: 0.643, alpha: 1),
        dark: NSColor(srgbRed: 0.392, green: 0.824, blue: 1.000, alpha: 1)
    )
    static let success = StudioInk.healthy
    static let warning = StudioInk.warning
    static let danger = StudioInk.danger
}

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Theme.bgCard)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Theme.stroke, lineWidth: 1)
            )
    }
}

/// Supporting words in a list row that can be selected. The ink is too dark on the selection colour.
private struct RowDetail: ViewModifier {
    @Environment(\.backgroundProminence) private var prominence
    func body(content: Content) -> some View {
        content.foregroundStyle(prominence == .increased ? Color.primary : StudioInk.secondary)
    }
}

/// Values in a form. The system draws them in a grey that is too faint for words.
struct ReadableLabeledContent: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        LabeledContent {
            configuration.content.foregroundStyle(StudioInk.secondary)
        } label: { configuration.label }
    }
}

extension View {
    func rowDetail() -> some View { modifier(RowDetail()) }
    func anbCard() -> some View { modifier(CardStyle()) }
}
