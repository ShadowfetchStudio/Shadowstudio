import SwiftUI
import StudioKit

struct UpdateSettings: View {
    nonisolated static let repository = StudioSupport.repository

    var body: some View {
        Form {
            Text("Shadow Studio includes all six tools. Update the whole application together.")
            Link("View Shadow Studio Releases", destination: StudioSupport.releases)
        }.padding()
    }
}
