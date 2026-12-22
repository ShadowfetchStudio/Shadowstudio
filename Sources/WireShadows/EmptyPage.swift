import StudioKit
import SwiftUI

/// Use for every empty page in Wire. The system's own grey is too faint for its words.
struct EmptyPage<Actions: View>: View {
    let title: String
    let systemImage: String
    let detail: String
    let actions: Actions

    init(_ title: String, systemImage: String, detail: String = "", @ViewBuilder actions: () -> Actions) {
        self.title = title
        self.systemImage = systemImage
        self.detail = detail
        self.actions = actions()
    }

    var body: some View {
        ContentUnavailableView {
            Label {
                Text(title).foregroundStyle(StudioInk.secondary)
            } icon: {
                Image(systemName: systemImage)
            }
        } description: {
            if !detail.isEmpty { Text(detail).foregroundStyle(StudioInk.secondary) }
        } actions: { actions }
    }
}

extension EmptyPage where Actions == EmptyView {
    init(_ title: String, systemImage: String, detail: String = "") {
        self.init(title, systemImage: systemImage, detail: detail) { EmptyView() }
    }
}
