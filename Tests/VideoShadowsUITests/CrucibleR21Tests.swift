import Foundation
import StudioTestSupport
import Testing
@testable import VideoShadowsUI

struct CrucibleR21Tests {
    @Test func readBoundedRegularURLListsOnly() throws {
        let dir = StudioTestSpace.root.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let fifo = dir.appendingPathComponent("pipe")
        try #require(mkfifo(fifo.path, 0o600) == 0)
        #expect(AppModel.readURLList(fifo) == nil)
        let list = dir.appendingPathComponent("urls.txt")
        try Data("https://example.org".utf8).write(to: list)
        #expect(AppModel.readURLList(list) == "https://example.org")
        try Data(repeating: 65, count: 1_048_577).write(to: list)
        #expect(AppModel.readURLList(list) == nil)
    }
}
