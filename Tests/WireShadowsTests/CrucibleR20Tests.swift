import StudioTestSupport
import Foundation
import Testing
@testable import WireShadows

struct CrucibleR20Tests {
    @MainActor @Test func beginProfileClampsOutOfRangeBackupPreferences() throws {
        let defaults = StudioTestSpace.makeDefaults()
        let settings = SettingsStore(defaults: defaults)

        let raw = Data("""
        {
          "autoRefresh": true,
          "refreshMinutes": -5,
          "maxPerDesk": -1,
          "lookbackHours": -10.5,
          "bridgePort": 99999,
          "readerSize": 0
        }
        """.utf8)
        let prefs = try JSONDecoder().decode(MigrationSummary.Preferences.self, from: raw)
        settings.beginProfile(importing: prefs)

        #expect((5...120).contains(settings.refreshMinutes))
        #expect((5...50).contains(settings.maxPerDesk))
        #expect((2.0...48.0).contains(settings.lookbackHours))
        #expect((1024...65535).contains(settings.bridgePort))
        #expect((13...24).contains(settings.readerSize))

        // Also test upper-bound clamping.
        let highRaw = Data("""
        {
          "refreshMinutes": 9999,
          "maxPerDesk": 500,
          "lookbackHours": 999.0,
          "bridgePort": 80,
          "readerSize": 200
        }
        """.utf8)
        let highPrefs = try JSONDecoder().decode(MigrationSummary.Preferences.self, from: highRaw)
        settings.beginProfile(importing: highPrefs)

        #expect(settings.refreshMinutes == 120)
        #expect(settings.maxPerDesk == 50)
        #expect(settings.lookbackHours == 48)
        #expect((1024...65535).contains(settings.bridgePort))
        #expect(settings.readerSize == 24)
    }
}
