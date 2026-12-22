import SwiftUI

// The Mac's own secondary gray reads at about 3.95:1 on a light page, below 4.5:1. Use these for words.

/// Supporting words in a list row that can be selected. The ink is too dark on the selection color.
private struct RowDetail: ViewModifier {
    @Environment(\.backgroundProminence) private var prominence
    func body(content: Content) -> some View {
        content.foregroundStyle(prominence == .increased ? Color.primary : StudioInk.secondary)
    }
}

/// Values in a form. Set it once at the root of a window. It would also gray the title of a button or link in
/// the row, so a row with controls needs `controlRow()`.
package struct ReadableLabeledContent: LabeledContentStyle {
    package init() {}
    package func makeBody(configuration: Configuration) -> some View {
        LabeledContent {
            configuration.content.foregroundStyle(StudioInk.secondary)
        } label: { configuration.label }
    }
}

extension View {
    package func rowDetail() -> some View { modifier(RowDetail()) }

    /// A form row that holds controls keeps the system style. Color its words one by one.
    package func controlRow() -> some View { labeledContentStyle(.automatic) }

    /// For an empty page. Not for one with buttons, which would take the color too: style its words instead.
    package func emptyPageInk() -> some View {
        foregroundStyle(StudioInk.secondary, StudioInk.secondary)
    }

    /// Words that float over a video, a picture or another app. A material or glass takes its tone from what is
    /// behind it, so no ink reads on it everywhere. This surface is solid.
    package func floatingCard(cornerRadius: CGFloat = 12) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return background(Color(nsColor: .windowBackgroundColor), in: shape).overlay(shape.strokeBorder(.separator))
    }

    /// For the content of every popover, for the same reason.
    package func solidPopover() -> some View { presentationBackground(Color(nsColor: .windowBackgroundColor)) }
}
