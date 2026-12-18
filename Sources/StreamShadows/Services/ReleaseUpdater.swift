import SwiftUI

struct UpdateSettings: View {
    nonisolated static let repository = "ShadowfetchStudio/Shadowstudio"

    var body: some View {
        Form {
            Text("Shadow Studio includes all six tools. Update the whole application together.")
            Link("View Shadow Studio releases", destination: URL(string: "https://github.com/\(Self.repository)/releases/latest")!)
        }.padding()
    }
}
