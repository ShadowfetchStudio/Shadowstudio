import XCTest
@testable import StreamShadows

/// SS-101. Only the names are checked. The Keychain is never read.
final class KeychainNameTests: XCTestCase {
    func testNoCopyUsesTheOlderAppsSavedKeys() {
        XCTAssertEqual(KeychainStore.appService(for: "studio.shadowfetch.shadowstudio"), "studio.shadowfetch.shadowstudio")
        XCTAssertEqual(KeychainStore.appService(for: "studio.shadowfetch.shadowstudio.test"), "studio.shadowfetch.shadowstudio.test")
        XCTAssertEqual(KeychainStore.appService(for: "com.example.made-up"), "com.example.made-up")
        // `swift run` and other programs outside an app bundle have no identifier.
        for none in [nil, ""] {
            XCTAssertEqual(KeychainStore.appService(for: none), "com.shadowfetch.streamshadows.test.unnamed")
        }
        XCTAssertNotEqual(KeychainStore.appService, "com.shadowfetch.streamshadows")
        XCTAssertNotEqual(KeychainStore.appService, "studio.shadowfetch.shadowstudio")
    }
}
