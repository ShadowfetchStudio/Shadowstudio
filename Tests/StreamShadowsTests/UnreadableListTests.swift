import Foundation
import Security
import XCTest
@testable import StreamShadows

/// Scenes or profiles from a newer build must not cost a person the rest of the list.
final class UnreadableListTests: XCTestCase {
    private struct EmptyKeys: StreamKeyStorage, WidgetAddressStorage {
        func loadStreamKey(for platform: StreamingPlatform) -> String { "" }
        func saveStreamKey(_ key: String, for platform: StreamingPlatform) -> OSStatus { errSecSuccess }
        func load(account: String) -> String { "" }
        func save(_ key: String, account: String) -> OSStatus { errSecSuccess }
        func delete(account: String) -> OSStatus { errSecSuccess }
    }

    @MainActor
    private func open(_ defaults: UserDefaults) -> StreamViewModel {
        StreamViewModel(defaults: defaults, keychain: EmptyKeys(), serverKeychain: EmptyKeys(), browserKeychain: EmptyKeys())
    }

    /// Two saved entries, the second with a value this build does not know.
    private func withUnknown<T: Encodable>(_ entries: [T], _ key: String) throws -> Data {
        var list = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(entries)) as? [[String: Any]])
        list[1][key] = "from-a-newer-build"
        return try JSONSerialization.data(withJSONObject: list)
    }

    @MainActor
    func testAnUnknownSceneKeepsTheOthersAndTheOriginalData() throws {
        for migrated in [true, false] {
            let defaults = TestStorage.makeDefaults()
            let original = try withUnknown([ScenePreset.slate(id: "mine", name: "My Scene", icon: "star"),
                                            ScenePreset.slate(id: "newer", name: "Newer", icon: "star")], "sourceMode")
            defaults.set(original, forKey: "scenePresets")
            defaults.set(migrated, forKey: "studio3SceneMigration")
            _ = open(defaults) // Opening twice must not add a second copy.
            let model = open(defaults)
            XCTAssertEqual(model.scenes.first?.name, "My Scene")
            XCTAssertFalse(model.scenes.contains { $0.id == "newer" })
            XCTAssertEqual(defaults.data(forKey: "scenePresets"), original, "Loading must not rewrite the list")
            XCTAssertTrue(model.statusBanner?.contains("scenes") == true)

            model.renameScene("mine", to: "Renamed")
            XCTAssertNotEqual(defaults.data(forKey: "scenePresets"), original)
            XCTAssertEqual(defaults.array(forKey: "scenePresets.unreadable") as? [Data], [original])
            let next = open(defaults)
            XCTAssertEqual(next.scenes.first?.name, "Renamed")
            XCTAssertNil(next.statusBanner)
        }
    }

    @MainActor
    func testAnUnknownProfileKeepsTheOthersAndTheOriginalData() throws {
        let defaults = TestStorage.makeDefaults()
        let writer = open(TestStorage.makeDefaults())
        writer.saveProfile(named: "Mine")
        writer.saveProfile(named: "Newer")
        let original = try withUnknown(writer.profiles, "quality")
        defaults.set(original, forKey: "profiles")
        let model = open(defaults)
        XCTAssertEqual(model.profiles.map(\.name), ["Mine"])
        XCTAssertEqual(defaults.data(forKey: "profiles"), original, "Loading must not rewrite the list")
        XCTAssertTrue(model.statusBanner?.contains("profiles") == true)
        model.saveProfile(named: "Another")
        XCTAssertEqual(defaults.array(forKey: "profiles.unreadable") as? [Data], [original])
        XCTAssertEqual(open(defaults).profiles.map(\.name), ["Mine", "Another"])
    }

    @MainActor
    func testDamagedListsAreKeptAndNamedTogether() {
        let defaults = TestStorage.makeDefaults(), damaged = Data("not a list".utf8)
        defaults.set(damaged, forKey: "scenePresets")
        defaults.set(damaged, forKey: "profiles")
        let model = open(defaults)
        XCTAssertEqual(model.scenes, ScenePreset.defaults)
        XCTAssertTrue(model.statusBanner?.contains("scenes and profiles") == true)
        model.renameScene(model.scenes[0].id, to: "Edited")
        XCTAssertEqual(defaults.array(forKey: "scenePresets.unreadable") as? [Data], [damaged])
        XCTAssertEqual(defaults.array(forKey: "profiles.unreadable") as? [Data], [damaged])
    }

    @MainActor
    func testHealthyListsLoadWithoutANotice() throws {
        let defaults = TestStorage.makeDefaults()
        defaults.set(try JSONEncoder().encode(ScenePreset.defaults), forKey: "scenePresets")
        let model = open(defaults)
        XCTAssertEqual(model.scenes, ScenePreset.defaults)
        XCTAssertNil(model.statusBanner)
        XCTAssertNil(defaults.object(forKey: "scenePresets.unreadable"))
    }
}
