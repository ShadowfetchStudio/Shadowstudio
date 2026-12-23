import Foundation
import Testing
@testable import VideoShadowsCore
@testable import VideoShadowsUI

@MainActor struct DownloadFolderTests {
    private static let shipped = "studio.shadowfetch.shadowstudio"

    /// SS-100. A chosen folder is the person's decision. Only the default moves.
    @Test func onlyTheShippedAppSavesToItsDownloadsFolder() {
        #expect(OutputOptions().forThisCopy(app: Self.shipped).destination == NSHomeDirectory() + "/Downloads/Shadow Studio")
        for other in [nil, Self.shipped + ".test"] {
            #expect(OutputOptions().forThisCopy(app: other).destination == NSHomeDirectory() + "/Downloads/Shadow Studio Test")
            #expect(OutputOptions().forThisCopy(app: other).forThisCopy(app: other) == OutputOptions().forThisCopy(app: other))
            #expect(OutputOptions(destination: "/Volumes/Example/Clips").forThisCopy(app: other).destination == "/Volumes/Example/Clips")
        }
        #expect(AppModel(engine: nil).options.destination.hasSuffix("/Shadow Studio Test"))
    }
}
