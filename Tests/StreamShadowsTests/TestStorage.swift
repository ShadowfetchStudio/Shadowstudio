import StudioTestSupport
import Foundation
@testable import StreamShadows

/// Let a release or endurance run use the same volume as its scratch data even
/// when XCTest resets TMPDIR. Each test still owns its own UUID-named files.
enum TestStorage {
    static let root = chosen.map(StudioTestSpace.makeRoot) ?? StudioTestSpace.root

    /// The fault soak's log is the result of a run someone asked for. It stays in the folder they
    /// named, where `scripts/competing-load` reads it.
    static let evidence = chosen ?? root

    private static let chosen: URL? = {
        guard let path = ProcessInfo.processInfo.environment["STREAMSHADOWS_TEST_DIRECTORY"], !path.isEmpty else { return nil }
        return URL(fileURLWithPath: path, isDirectory: true).standardizedFileURL
    }()

    /// Every test's model is made with these. They hold no recordings folder, so the default one must not
    /// be the person's own.
    static func makeDefaults() -> UserDefaults {
        StudioTestSpace.useTestRooms()
        return StudioTestSpace.makeDefaults()
    }
}

extension FLVPacket {
    /// Minimal synthetic tag for testing replay timelines without any user media.
    static func fixture(timestamp: UInt32, keyframe: Bool = true) -> Self {
        var bytes = Data(count: 18)
        bytes[0] = keyframe ? 9 : 8
        bytes[3] = 3
        bytes[4] = UInt8(truncatingIfNeeded: timestamp >> 16)
        bytes[5] = UInt8(truncatingIfNeeded: timestamp >> 8)
        bytes[6] = UInt8(truncatingIfNeeded: timestamp)
        bytes[7] = UInt8(truncatingIfNeeded: timestamp >> 24)
        bytes[11] = keyframe ? 0x17 : 0xAF
        bytes[12] = 1
        bytes[17] = 14
        return FLVPacket(data: bytes)
    }
}
