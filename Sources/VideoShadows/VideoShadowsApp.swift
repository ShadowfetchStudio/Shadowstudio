import Darwin
import Foundation
import SwiftUI
import VideoShadowsCore
import VideoShadowsUI

/// The 2.8 background queue LaunchAgent and worker processes call `VideoShadows.app/Contents/MacOS/VideoShadows`
/// with engine arguments. Hand those straight to the embedded engine before any UI starts.
public func forwardEngineArgumentsIfNeeded() {
    let arguments = CommandLine.arguments
    guard arguments.count >= 2, ["--background-queue", "--worker-task", "--engine"].contains(arguments[1]) else { return }
    guard let engine = EngineLocator.bundledEngine else {
        FileHandle.standardError.write(Data("Import: the embedded engine is missing.\n".utf8))
        exit(70)
    }
    var environment = EngineLocator.environment()
    environment["VIDEOSHADOWS_SKIP_PREFERENCES_MIGRATION"] = "1"
    let forwarded = arguments[1] == "--engine" ? Array(arguments.dropFirst(2)) : Array(arguments.dropFirst())
    let argv = ([engine.path] + forwarded).map { strdup($0) } + [nil]
    execve(engine.path, argv, environment.map { strdup("\($0.key)=\($0.value)") } + [nil])
    FileHandle.standardError.write(Data("Import: could not start the engine (\(errno)).\n".utf8))
    exit(71)
}

@MainActor
public final class ImportDesk {
    public let model = AppModel(engine: EngineLocator.configuration().map(EngineClient.init(configuration:)))
    public init() {}
    public var workspace: some View { ContentView(model: model) }
    public var commands: some Commands { VideoShadowsCommands(model: model) }
    public var settings: some View { SettingsView(model: model) }
    public func shutdown() async { await model.shutdown() }
    public func selection() async throws -> URL? {
        guard let engine = model.engine, model.selectedJobList.count == 1,
              let job = model.selectedJobList.first else { return nil }
        let info = try await engine.request("media.info", ["id": .string(job.id)], as: MediaInfo.self)
        guard !info.media.isEmpty else { return nil }
        return URL(fileURLWithPath: info.media)
    }
}
