import Darwin
import Foundation
import StudioTestSupport
import Testing
@testable import ClipShadows

@Suite("Crucible R29 — ProjectLibrary.save symlink & file-type boundaries")
struct CrucibleR29ProjectLibraryTests {
    /// SS29-03: ProjectLibrary.save(_:replacing:) must refuse a symlinked .previous backup
    /// file and must reject a non-regular file (e.g. directory) at revision.url.
    @Test func saveRefusesSymlinkedBackupAndNonRegularTarget() throws {
        let root = StudioTestSpace.root.appending(path: "r29-proj-\(UUID())", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: root) }
        let library = try ProjectLibrary(root: root)

        var project = ClipProject()
        project.name = "Crucible"
        let rev = try library.create(project)

        // 1. Place a symlink at <uuid>.json.previous pointing to an outside file.
        let victim = root.appending(path: "victim.txt")
        try Data("keep-me".utf8).write(to: victim)
        let backup = library.backupURL(rev.url)
        try FileManager.default.createSymbolicLink(at: backup, withDestinationURL: victim)

        project.name = "Updated"
        #expect(throws: (any Error).self) {
            _ = try library.save(project, replacing: rev)
        }
        // Symlink and victim must remain intact; primary project file must remain unchanged.
        var linkInfo = stat()
        #expect(lstat(backup.path, &linkInfo) == 0)
        #expect(linkInfo.st_mode & S_IFMT == S_IFLNK)
        #expect(try Data(contentsOf: victim) == Data("keep-me".utf8))
        #expect(try library.open(rev.url).project.name == "Crucible")
    }
}

@Suite("Crucible R29 — SubtitleFile parser benchmark")
struct CrucibleR29SubtitleBenchmark {
    @Test func parseLargeVTTTranscript() throws {
        var lines = ["WEBVTT", ""]
        let count = 5_000
        lines.reserveCapacity(count * 4 + 2)
        for i in 0..<count {
            let startSec = i * 2
            let endSec = startSec + 1
            let sH = startSec / 3600, sM = (startSec / 60) % 60, sS = startSec % 60
            let eH = endSec / 3600, eM = (endSec / 60) % 60, eS = endSec % 60
            lines.append(String(format: "%02d:%02d:%02d.000 --> %02d:%02d:%02d.800", sH, sM, sS, eH, eM, eS))
            if i % 10 == 0 {
                lines.append("<i>Speaker &amp; Guest</i>: Highlight line number \(i)")
            } else {
                lines.append("Regular spoken subtitle line number \(i) with ordinary punctuation.")
            }
            lines.append("")
        }
        let payload = lines.joined(separator: "\n")

        // Warmup
        let warm = try SubtitleFile.read(payload)
        #expect(warm.cues.count == count)
        #expect(warm.cues[0].text == "Speaker & Guest: Highlight line number 0")
        #expect(warm.cues[1].text == "Regular spoken subtitle line number 1 with ordinary punctuation.")

        var samples: [Double] = []
        let clock = ContinuousClock()
        for _ in 0..<5 {
            let elapsed = try clock.measure {
                let parsed = try SubtitleFile.read(payload)
                #expect(parsed.cues.count == count)
            }
            let ms = Double(elapsed.components.seconds) * 1000.0 + Double(elapsed.components.attoseconds) / 1e15
            samples.append(ms)
        }
        samples.sort()
        print(String(format: "BENCH SubtitleFile.read 5000 cues: median=%.2f ms min=%.2f ms max=%.2f ms",
                     samples[samples.count / 2], samples.first!, samples.last!))
    }
}
