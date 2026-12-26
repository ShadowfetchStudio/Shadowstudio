import XCTest

/// Integer labels only. No descriptor, socket, process, timer or network is used.
final class FaultProxyOwnershipTests: XCTestCase {
    func testResetWhileAPumpIsSuspendedCannotBorrowAnotherConnection() throws {
        var table = FaultProxyOwnership()
        let old = try XCTUnwrap(table.register(client: 41, upstream: 42, ticket: table.epoch))
        XCTAssertEqual(table.reset().sorted(), [41, 42])
        // The old code closes both numbers before either direction exits. A new
        // connection reusing just one then loses it to the old pump's defer.
        let overlapping = table.register(client: 41, upstream: 73, ticket: table.epoch)
        XCTAssertFalse(table.active(old, publishing: true), "old read must not run on the new connection")
        XCTAssertNil(table.finish(old, publishing: false), "old defer must not close a borrowed descriptor")
        if let overlapping {
            XCTAssertTrue(table.active(overlapping, publishing: true), "old defer removed the next client")
            XCTFail("the old pump still holds this descriptor")
            return
        }
        XCTAssertEqual(table.finish(old, publishing: true), .reset)
        let fresh = try XCTUnwrap(table.register(client: 41, upstream: 73, ticket: table.epoch))
        XCTAssertFalse(table.active(old, publishing: true))
        XCTAssertNil(table.finish(old, publishing: true))
        XCTAssertTrue(table.active(fresh, publishing: true))
        XCTAssertTrue(table.active(fresh, publishing: false))
        XCTAssertNil(table.finish(fresh, publishing: true))
        XCTAssertEqual(table.finish(fresh, publishing: false), .eof)
    }

    func testEOFWaitsForTheOtherDirectionAndDuplicateReturnsAreInert() throws {
        var table = FaultProxyOwnership()
        let pair = try XCTUnwrap(table.register(client: 61, upstream: 62, ticket: table.epoch))
        XCTAssertNil(table.finish(pair, publishing: true))
        XCTAssertFalse(table.active(pair, publishing: false))
        XCTAssertNil(table.finish(pair, publishing: true))
        XCTAssertNil(table.register(client: 88, upstream: 62, ticket: table.epoch))
        XCTAssertEqual(table.finish(pair, publishing: false), .eof)
        XCTAssertNil(table.finish(pair, publishing: false))
        XCTAssertTrue(table.reset().isEmpty)
    }

    func testPendingConnectCannotOutliveItsFaultEpoch() throws {
        var table = FaultProxyOwnership()
        let pending = table.epoch
        XCTAssertTrue(table.reset().isEmpty)
        XCTAssertNil(table.register(client: 21, upstream: 22, ticket: pending))
        let current = try XCTUnwrap(table.register(client: 21, upstream: 22, ticket: table.epoch))
        XCTAssertTrue(table.active(current, publishing: true))
        XCTAssertNil(table.finish(current, publishing: true))
        XCTAssertEqual(table.finish(current, publishing: false), .eof)
    }

    func testRepeatedResetsAndBothPumpExitOrdersCloseExactlyOnce() throws {
        var table = FaultProxyOwnership()
        for step in 0..<1_024 {
            let first = step.isMultiple(of: 2)
            let force = (step / 2).isMultiple(of: 2)
            let pair = try XCTUnwrap(table.register(client: 11, upstream: 12, ticket: table.epoch))
            if force {
                XCTAssertEqual(table.reset().sorted(), [11, 12])
                XCTAssertTrue(table.reset().isEmpty)
            }
            guard table.finish(pair, publishing: first) == nil,
                  table.finish(pair, publishing: first) == nil,
                  table.finish(pair, publishing: !first) == (force ? .reset : .eof),
                  table.finish(pair, publishing: !first) == nil else {
                XCTFail("wrong close ownership at deterministic step \(step)")
                return
            }
            let replacement = try XCTUnwrap(table.register(client: 12, upstream: 11, ticket: table.epoch))
            guard !table.active(pair, publishing: first),
                  table.finish(pair, publishing: !first) == nil,
                  table.active(replacement, publishing: !first),
                  table.finish(replacement, publishing: !first) == nil,
                  table.finish(replacement, publishing: first) == .eof else {
                XCTFail("stale pump affected replacement at deterministic step \(step)")
                return
            }
        }
    }
}
