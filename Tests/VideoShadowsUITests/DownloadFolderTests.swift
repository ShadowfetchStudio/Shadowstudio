import Foundation
import Testing
@testable import VideoShadowsCore
@testable import VideoShadowsUI

@MainActor struct DownloadFolderTests {
    private static let shipped = "studio.shadowfetch.shadowstudio"

    /// SS-100. A chosen folder is the person's decision. Only the default moves.
    @Test func onlyTheShippedAppSavesToItsDownloadsFolder() {
        #expect(OutputOptions().forThisCopy(app: Self.shipped).destination == NSHomeDirectory() + "/Downloads/Shadow Studio")
        for other in [nil, Self.shipped + ".test"] {
            #expect(OutputOptions().forThisCopy(app: other).destination == NSHomeDirectory() + "/Downloads/Shadow Studio Test")
            #expect(OutputOptions().forThisCopy(app: other).forThisCopy(app: other) == OutputOptions().forThisCopy(app: other))
            #expect(OutputOptions(destination: "/Volumes/Example/Clips").forThisCopy(app: other).destination == "/Volumes/Example/Clips")
        }
        #expect(AppModel(engine: nil).options.destination.hasSuffix("/Shadow Studio Test"))
    }

    /// `Shadowstudio --engine add` without a folder leaves the choice to the engine.
    @Test func theEngineUsesTheSameDownloadsFolder() throws {
        let home = try LibraryRestoreTests.Home()
        defer { try? FileManager.default.removeItem(at: home.root) }
        func destination(_ app: String?, inherited: String? = nil) throws -> String {
            let job = Process(), output = Pipe()
            job.executableURL = LibraryRestoreTests.Home.python
            job.environment = EngineLocator.environment(home.environment.merging(["VIDEOSHADOWS_DOWNLOADS_FOLDER": inherited].compactMapValues { $0 }) { $1 }, app: app)
            job.arguments = ["-c", """
                import argparse
                from videoshadows.cli import _add_output_args
                from videoshadows.models import Options
                parser = argparse.ArgumentParser()
                _add_output_args(parser)
                chosen = parser.parse_args([]).destination
                assert chosen == Options().destination
                print(chosen, end="")
                """]
            job.standardOutput = output
            try job.run()
            let data = try output.fileHandleForReading.readToEnd() ?? Data()
            job.waitUntilExit()
            #expect(job.terminationStatus == 0)
            return String(decoding: data, as: UTF8.self)
        }
        let downloads = home.root.path + "/Downloads/Shadow Studio"
        for inherited in [nil, "", "Elsewhere"] { #expect(try destination(Self.shipped, inherited: inherited) == downloads) }
        for other in [nil, Self.shipped + ".test"] { #expect(try destination(other) == downloads + " Test") }
    }
}
