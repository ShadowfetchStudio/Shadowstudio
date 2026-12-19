import AVFoundation
import CoreImage
import Foundation
import Testing
@testable import ClipShadows

/// The requested soak, up to eight hours. The time limit follows it with ten minutes to spare.
private let soakSeconds = min(28_800, max(1, Int(ProcessInfo.processInfo.environment["CS_SOAK_SECONDS"] ?? "") ?? 1))

/// One long-lived editor. Generated media only. Run with --filter EnduranceTests.
@Suite(.timeLimit(.minutes(soakSeconds / 60 + 10)))
@MainActor
struct EnduranceTests {
    @Test(.enabled(if: ProcessInfo.processInfo.environment["CS_SOAK_SECONDS"] != nil))
    func sustainedEditing() async throws {
        let env = ProcessInfo.processInfo.environment
        let seconds = soakSeconds
        let burst = env["CS_STRESS_BURST"] == "1"
        let preview = env["CS_SOAK_PREVIEW"] == "1"
        let output = URL(fileURLWithPath: try #require(env["CS_SOAK_LOG"]))
        let file = try FileHandle(forWritingTo: output)
        defer { try? file.close() }
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: preview)
        if preview { editor.player.isMuted = true }
        let v = try await fixture.video("Sky", color: .blue, frames: 30)
        let s = try fixture.still("Light", color: .red)
        let a = try fixture.tone("Score", duration: 3, silence: 1..<1.6)
        var p = ClipProject()
        p.canvas = .hd1080p16x9
        p.fps = .fps30
        p.mediaPool = [v, s, a]
        for asset in p.mediaPool {
            try FileManager.default.copyItem(at: fixture.root.appending(path: asset.relativePath),
                                             to: editor.mediaDir.appending(path: asset.relativePath))
        }
        for _ in 0..<60 {
            p.append(v)
            p.append(s)
            p.append(a, on: .audioMusic)
        }
        editor.makeProject(p)
        let url = try #require(editor.revision?.url)
        let tone = try #require(editor.resolveMediaURL(for: a.id))
        let start = ProcessInfo.processInfo.systemUptime
        var n = 0
        let extra = preview ? ",rebuild_ms,picture_ms" : ""
        try file.write(contentsOf: Data("pid,cycle,elapsed,edits_ms,save_ms,compose_ms,total_ms,export,bytes\(extra)\n".utf8))
        while ProcessInfo.processInfo.systemUptime - start < Double(seconds) {
            let now = ProcessInfo.processInfo.systemUptime
            let clip = p.clips[3 * (n % 60)]
            editor.focus(clip, at: clip.timelineStart + 0.5)
            editor.splitSelectedOrPlayhead()
            try #require(editor.project.clips.count == 181)
            editor.undoManager.undo()
            editor.undoManager.redo()
            editor.undoManager.undo()
            editor.showPage(.color)
            editor.insertCaption()
            editor.selectedCaption?.text = "A new day"
            editor.showPage(.edit)
            editor.undoManager.undo()
            editor.undoManager.undo()
            editor.showPage(.edit)
            try #require(editor.project.captions.isEmpty && editor.project.clips == p.clips)
            editor.edit("Rename") { $0.name = "Studio \(n)" }
            let edited = ProcessInfo.processInfo.systemUptime
            try #require(editor.flush())
            let saved = ProcessInfo.processInfo.systemUptime
            let previous = preview ? editor.player.currentItem : nil
            editor.openProject(url)
            try #require(editor.errorBanner == nil && editor.project.name == "Studio \(n)")
            let project = editor.project
            var previewTiming = ""
            if preview {
                let began = ContinuousClock.now
                await editor.rebuildTask?.value
                let item = try #require(editor.player.currentItem)
                try #require(item !== previous && editor.canPlayPreview && editor.errorBanner == nil)
                let output = AVPlayerItemVideoOutput(pixelBufferAttributes: nil)
                item.add(output)
                defer { item.remove(output) }
                let ready = ContinuousClock.now
                for i in 0..<120 {
                    let cut = project.clips[3 * ((i * 37 + n) % 60)]
                    editor.seek(to: cut.timelineStart + 0.25)
                }
                let target = CMTime(seconds: clip.timelineStart + 0.5, preferredTimescale: 30)
                editor.seek(to: target.seconds)
                try await output.verifyPicture(at: target, playingOn: editor.player)
                try #require(editor.playhead == target.seconds && editor.errorBanner == nil)
                let picture = ContinuousClock.now
                previewTiming = ",\((ready - began) / .milliseconds(1)),\((picture - ready) / .milliseconds(1))"
            }
            let resolver = editor.resolver(for: project)
            let tick = ProcessInfo.processInfo.systemUptime
            let timeline = try await CompositionBuilder.build(project: project, resolveURL: resolver,
                                                              renderSizeOverride: CGSize(width: 320, height: 180))
            try #require(timeline.composition.duration.seconds == 180)
            let composed = ProcessInfo.processInfo.systemUptime
            let analysis = try await AudioAnalysis.scan(tone, start: 0.2, end: 2.8, threshold: -36, minimumPause: 0.55)
            try #require(analysis.ranges.count == 2)
            let exporting = n.isMultiple(of: 10)
            if exporting {
                let movie = fixture.root.appending(path: "Range.mp4")
                try await HardwareExporter.export(project: project, resolveURL: resolver, codec: .h264, canvas: project.canvas,
                    fps: project.fps, destinationURL: movie, range: 0.5..<1.5) { _, _ in }
                let duration = try await AVURLAsset(url: movie).load(.duration)
                try #require(abs(duration.seconds - 1) < 0.005)
                try FileManager.default.removeItem(at: movie)
            }
            let done = ProcessInfo.processInfo.systemUptime
            let paths = try FileManager.default.subpathsOfDirectory(atPath: fixture.root.path)
            var bytes = 0
            for path in paths {
                bytes += try fixture.root.appending(path: path).resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            }
            try #require(bytes < 64 * 1024 * 1024 && paths.count < 100)
            let row = "\(getpid()),\(n),\(done-start),\((edited-now)*1000),\((saved-edited)*1000),\((composed-tick)*1000),\((done-now)*1000),\(exporting ? 1 : 0),\(bytes)\(previewTiming)\n"
            try file.write(contentsOf: Data(row.utf8))
            n += 1
            let remaining = start + Double(seconds) - ProcessInfo.processInfo.systemUptime
            let delay = min(remaining, max(0, now + 6 - ProcessInfo.processInfo.systemUptime))
            if !burst && delay > 0 { try await Task.sleep(for: .seconds(delay)) }
        }
        try #require(n > 0)
        print("Completed \(n) editing cycles in \(ProcessInfo.processInfo.systemUptime - start) s.")
    }
}
