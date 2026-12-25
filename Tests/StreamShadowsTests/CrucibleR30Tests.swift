import Foundation
import XCTest
@testable import StreamShadows

final class CrucibleR30Tests: XCTestCase {
    private static let validHeader = Data([0x46, 0x4C, 0x56, 0x01, 0x05, 0x00, 0x00, 0x00, 0x09, 0x00, 0x00, 0x00, 0x00])

    /// SS30-03: FLVParser must reject corrupt FLV headers with non-zero upper DataOffset bytes
    /// or non-zero PreviousTagSize0.
    func testFLVParserRejectsCorruptHeaderDataOffsetAndPreviousTagSize0() {
        var badOffset = Self.validHeader
        badOffset[5] = 0x01 // DataOffset = 0x01000009 instead of 9
        var parser1 = FLVParser()
        XCTAssertThrowsError(try parser1.feed(badOffset) { _, _ in })

        var badPrevSize0 = Self.validHeader
        badPrevSize0[12] = 0x04 // PreviousTagSize0 = 4 instead of 0
        var parser2 = FLVParser()
        XCTAssertThrowsError(try parser2.feed(badPrevSize0) { _, _ in })
    }

    /// SS30-03: FLVParser must reject unknown FLV tag types and mismatched PreviousTagSize trailers.
    func testFLVParserRejectsInvalidTagTypeAndMismatchedPreviousTagSize() {
        // Invalid tag type (0xFF)
        var badTypePacket = FLVPacket.fixture(timestamp: 100, keyframe: true).data
        badTypePacket[0] = 0xFF
        var parser1 = FLVParser()
        XCTAssertThrowsError(try parser1.feed(Self.validHeader + badTypePacket) { _, _ in })

        // Mismatched PreviousTagSize trailer (should be 14, corrupt to 99)
        var badTrailerPacket = FLVPacket.fixture(timestamp: 100, keyframe: true).data
        badTrailerPacket[badTrailerPacket.count - 1] = 99
        var parser2 = FLVParser()
        XCTAssertThrowsError(try parser2.feed(Self.validHeader + badTrailerPacket) { _, _ in })
    }

    /// SS30-03: Valid FLV headers and tags continue to parse cleanly.
    func testFLVParserAcceptsValidHeaderAndTags() throws {
        var parser = FLVParser()
        var received: [FLVPacket] = []
        let tag1 = FLVPacket.fixture(timestamp: 0, keyframe: true).data
        let tag2 = FLVPacket.fixture(timestamp: 33, keyframe: false).data
        try parser.feed(Self.validHeader + tag1 + tag2) { packet, _ in
            received.append(packet)
        }
        XCTAssertEqual(received.count, 2)
        XCTAssertEqual(received[0].timestamp, 0)
        XCTAssertEqual(received[1].timestamp, 33)
    }
}
