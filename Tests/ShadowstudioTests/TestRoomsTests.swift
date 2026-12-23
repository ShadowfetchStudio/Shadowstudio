import Foundation
import StudioTestSupport
import Testing
@testable import ClipShadows
@testable import SnapShadows
@testable import StreamShadows
@testable import VideoShadowsUI
@testable import VoiceShadows
@testable import WireShadows

/// Tests run on people's own Macs, next to the installed app.
struct TestRoomsTests {
    @Test func noTestReachesTheInstalledAppsLibrariesOrSettings() throws {
        let rooms = StudioTestSpace.useTestRooms(settings: AppPaths.bundleId)
        let folders = [AppPaths.profile, AppPaths.legacyProfile, ProjectLocation.root(), StudioLocations.resolve().dataRoot,
                       StudioLocations.standardSupportFolder(), MediaStore.defaultFolder,
                       LocalRecorder.defaultRecordingsDirectory()].map(\.path)
            + [try #require(ProcessInfo.processInfo.environment["VIDEOSHADOWS_HOME"])]
        for folder in folders { #expect(folder.hasPrefix(rooms.path + "/"), "\(folder)") }
        #expect(rooms.path.hasPrefix(StudioTestSpace.root.standardizedFileURL.path + "/"))
        #expect(StudioTestSpace.isTestSuite(AppPaths.bundleId))
        // Even a test that forgets the folders must not get the installed app's settings.
        #expect(StudioTestSpace.isTestSuite(AppPaths.bundleId(home: nil, app: Bundle.main.bundleIdentifier)))
        #expect(!StudioTestSpace.isTestSuite(AppPaths.production))
    }
}
