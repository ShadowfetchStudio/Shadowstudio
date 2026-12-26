import Foundation
import StudioKit
import StudioTestSupport
import Testing

struct PrivatePreferencesTests {
    @Test func onlyATestCopyCanRedirectPreferences() {
        for name in ["studio-synthetic", "studio.preview.1234", "ai.shadowfetch.wireshadows.test.1234"] {
            #expect(StudioCopy.preferences(name, app: StudioCopy.shipped, root: "/fixture") == name)
            #expect(StudioCopy.preferences(name, app: nil, root: nil) == name)
            #expect(StudioCopy.preferences(name, app: nil, root: "/fixture") == "/fixture/" + name)
        }
    }

    @Test func privateDomainsSurviveReopeningAndDoNotShareValues() throws {
        let root = StudioTestSpace.root
        let suite = StudioTestSpace.suite("isolated")
        let name = URL(fileURLWithPath: suite).lastPathComponent
        #expect(StudioCopy.preferences(name, app: nil, root: root.path) == suite)
        let original = try #require(UserDefaults(suiteName: suite))
        original.set("blue", forKey: "synthetic-colour")
        #expect(original.synchronize())
        let file = root.appendingPathComponent(name).appendingPathExtension("plist")
        let data = try Data(contentsOf: file)
        let stored = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: String]
        #expect(stored?["synthetic-colour"] == "blue")
        let reopened = try #require(UserDefaults(suiteName: suite))
        #expect(reopened.string(forKey: "synthetic-colour") == "blue")
        let other = try #require(UserDefaults(suiteName: StudioTestSpace.suite("different-room")))
        #expect(other.string(forKey: "synthetic-colour") == nil)
        original.removePersistentDomain(forName: suite)
        #expect(original.synchronize())
    }
}
