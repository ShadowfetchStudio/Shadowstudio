import Foundation
import StudioKit
import Testing

/// SS-100. A copy that is not the shipped app must never open a person's own libraries.
struct StudioCopyTests {
    @Test func onlyTheExactIdentifierIsTheShippedApp() {
        #expect(StudioCopy.shipped == "studio.shadowfetch.shadowstudio")
        #expect(StudioCopy.folder("studio.shadowfetch.shadowstudio") == "Shadowstudio")
        for other in [nil, "", " ", "studio.shadowfetch.shadowstudio.test", "studio.shadowfetch.shadowstudio2",
                      "com.example.studio.shadowfetch.shadowstudio", "studio.shadowfetch.Shadowstudio",
                      "studio.shadowfetch", "studio.shadowfetch.shadowstudio ", "com.example.made-up"] {
            #expect(!StudioCopy.isShipped(other) && StudioCopy.folder(other) == "Shadowstudio Test", "\(other ?? "no identifier")")
        }
        #expect(!StudioCopy.isShipped(), "A test run is a test copy")
    }
}
