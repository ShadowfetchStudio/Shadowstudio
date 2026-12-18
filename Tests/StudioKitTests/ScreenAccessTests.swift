import Foundation
import Testing
@testable import StudioKit

@MainActor
@Suite struct ScreenAccessTests {
    @Test func denialInOneRoomSurvivesReentryAndSwitchingRooms() throws {
        let name = "studio.access.fixture." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        var requests = 0
        func tryAgain() -> Bool {
            ScreenAccess.request(in: defaults, preflight: { false }, prompt: {
                requests += 1
                return false
            })
        }
        #expect(ScreenAccess(allowed: false, defaults: defaults) == .notRequested)
        let approved = ScreenAccess.request(in: defaults, preflight: { false }, prompt: {
            requests += 1
            #expect(!tryAgain())
            return false
        })
        #expect(!approved)
        #expect(ScreenAccess(allowed: false, defaults: defaults) == .denied)
        for _ in 0..<100 { #expect(!tryAgain()) }
        #expect(ScreenAccess.request(in: defaults, preflight: { true }, prompt: {
            Issue.record("A granted permission must not be requested again")
            return false
        }))
        #expect(ScreenAccess(allowed: true, defaults: defaults) == .allowed)
        #expect(!tryAgain())
        #expect(requests == 1)
    }
}
