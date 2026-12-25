import Foundation
import XCTest
@testable import StreamShadows

final class CrucibleR31Tests: XCTestCase {
    /// SS31-03: FloatRingBuffer.pop(count:), peek(count:), and discardOldest(_:) must handle
    /// non-positive counts safely without crashing or corrupting buffer state.
    func testFloatRingBufferHandlesNegativeAndZeroCountsSafely() {
        var buffer = FloatRingBuffer(capacity: 8)
        buffer.push([1, 2, 3, 4])

        XCTAssertEqual(buffer.peek(count: 0), [])
        XCTAssertEqual(buffer.peek(count: -3), [])
        XCTAssertEqual(buffer.count, 4)

        buffer.discardOldest(0)
        buffer.discardOldest(-2)
        XCTAssertEqual(buffer.count, 4)
        XCTAssertEqual(buffer.peek(count: 4), [1, 2, 3, 4])

        XCTAssertEqual(buffer.pop(count: 0), [])
        XCTAssertEqual(buffer.pop(count: -5), [])
        XCTAssertEqual(buffer.count, 4)
        XCTAssertEqual(buffer.pop(count: 4), [1, 2, 3, 4])
        XCTAssertEqual(buffer.count, 0)
    }
}
