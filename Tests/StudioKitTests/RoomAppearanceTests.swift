import SwiftUI
import StudioKit
import Testing

@Test func roomAppearanceRespectsBothExistingFormats() {
    #expect(RoomAppearance.allCases.map(\.code) == ["system", "light", "dark"])
    #expect(RoomAppearance.allCases.map(\.rawValue) == ["System", "Light", "Dark"])
    for value in RoomAppearance.allCases {
        #expect(RoomAppearance(code: value.code) == value)
        #expect(RoomAppearance(rawValue: value.rawValue) == value)
    }
    #expect(RoomAppearance(code: "sepia") == nil)
    #expect(RoomAppearance.system.colorScheme == nil)
    #expect(RoomAppearance.light.colorScheme == .light)
    #expect(RoomAppearance.dark.colorScheme == .dark)
}
