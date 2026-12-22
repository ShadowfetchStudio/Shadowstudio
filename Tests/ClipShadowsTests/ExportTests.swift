import StudioTestSupport
import AVFoundation
import CoreImage
import Foundation
import Testing
@testable import ClipShadows

@Suite(.serialized, .hangGuard)
struct ExportTests {
    @Test func rejectsRecreatedDestinationFolderDuringExport() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let manager = FileManager.default
        let folder = fixture.root.appending(path: "external")
        let original = fixture.root.appending(path: "detached")
        try manager.createDirectory(at: folder, withIntermediateDirectories: true)
        let target = folder.appending(path: "private.srt")
        let destination = try ExportDestination(url: target, replace: false)
        try manager.moveItem(at: folder, to: original)
        try manager.createDirectory(at: folder, withIntermediateDirectories: true)
        let text = Data("captions".utf8)
        try text.write(to: destination.staging)
        #expect(throws: EditorError.self) { try destination.commitSubtitles(expected: text) }
        #expect(!manager.fileExists(atPath: target.path))
        #expect(try Data(contentsOf: destination.staging) == text)
        try manager.removeItem(at: folder)
        try manager.moveItem(at: original, to: folder)
        try text.write(to: destination.staging)
        try destination.commitSubtitles(expected: text)
        #expect(try Data(contentsOf: target) == text)
    }

    /// A reconnected destination can present an entirely different folder at the same path.
    /// Recreate that transition without mounting or disconnecting a disk.
    @Test(arguments: [true, false])
    func anotherFolderAppearsImmediatelyBeforePublication(_ replace: Bool) throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let folder = fixture.root.appending(path: "volume")
        let offline = fixture.root.appending(path: "unavailable")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        let file = folder.appending(path: "cut.srt")
        let prior = Data("prior captions".utf8)
        if replace { try prior.write(to: file) }
        var destination = try ExportDestination(url: file, replace: replace)
        let staged = destination.staging
        let cleanup = destination.cleanupAction(ledger: nil)
        let captions = Data("updated subtitle".utf8)
        try captions.write(to: staged)
        let unrelated = Data("different folder".utf8)
        destination.beforePublication = {
            try FileManager.default.moveItem(at: folder, to: offline)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
            try unrelated.write(to: staged)
            if replace { try unrelated.write(to: file) }
        }
        #expect(throws: (any Error).self) { try destination.commitSubtitles(expected: captions) }
        cleanup()
        #expect(try Data(contentsOf: offline.appending(path: staged.lastPathComponent)) == captions)
        #expect(try Data(contentsOf: staged) == unrelated)
        if replace {
            #expect(try Data(contentsOf: offline.appending(path: "cut.srt")) == prior)
            #expect(try Data(contentsOf: file) == unrelated)
        } else {
            #expect(!FileManager.default.fileExists(atPath: file.path))
        }
    }

    @Test(arguments: [true, false])
    func cannotRetireCrashRecordLeavesPreviousExportIntact(replaced: Bool) throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let library = try ProjectLibrary(root: fixture.root)
        let ledger = library.staging
        let url = fixture.root.appending(path: "notes.srt")
        let prior = Data("approved".utf8)
        let captions = Data("finished".utf8)
        try prior.write(to: url)
        let destination = try ExportDestination(url: url, replace: true)
        let cleanup = destination.cleanupAction(ledger: ledger)
        try captions.write(to: destination.staging)
        let manager = FileManager.default
        let directory = ledger.directory
        let offline = fixture.root.appending(path: "unavailable")
        try manager.moveItem(at: directory, to: offline)
        if replaced { try manager.createDirectory(at: directory, withIntermediateDirectories: false) }
        #expect(throws: EditorError.self) { try destination.commitSubtitles(expected: captions) }
        if replaced { try manager.removeItem(at: directory) }
        try manager.moveItem(at: offline, to: directory)
        #expect(try Data(contentsOf: url) == prior)
        cleanup()
        #expect(!manager.fileExists(atPath: destination.staging.path))
    }

    @Test func crashSweepCannotConsumeTheDisplacedFileDuringExchange() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let library = try ProjectLibrary(root: fixture.root)
        let ledger = library.staging
        let media = library.media
        let url = fixture.root.appending(path: "notes.srt")
        let prior = Data("approved".utf8)
        let captions = Data("finished".utf8)
        try prior.write(to: url)
        var destination = try ExportDestination(url: url, replace: true)
        let cleanup = destination.cleanupAction(ledger: ledger)
        try captions.write(to: destination.staging)
        destination.swap = { stage, final in
            let result = renamex_np(stage.path, final.path, UInt32(RENAME_SWAP))
            #expect(result == 0)
            // Reproduce startup cleanup if the exporting process stopped here.
            _ = StagingTicketAge.expire(ledger)
            #expect(ledger.sweep(media: media, unregisteredAge: 0).removed.isEmpty)
            #expect((try? Data(contentsOf: stage)) == prior)
            return result
        }
        try destination.commitSubtitles(expected: captions)
        try Data("different file".utf8).write(to: destination.staging, options: .withoutOverwriting)
        cleanup()
        #expect(try Data(contentsOf: url) == captions)
        #expect(try Data(contentsOf: destination.staging) == Data("different file".utf8))
    }

    @Test(arguments: [true, false])
    func saveImmediatelyAfterExportExchangeCannotReportAnotherFileAsTheExport(moved: Bool) throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let url = fixture.root.appending(path: "cut.srt")
        let copy = fixture.root.appending(path: "new export.srt")
        let other = fixture.root.appending(path: "incoming.srt")
        let exported = Data("new captions".utf8)
        try Data("earlier".utf8).write(to: url)
        try Data("latest".utf8).write(to: other)
        var destination = try ExportDestination(url: url, replace: true)
        let cleanup = destination.cleanupAction(ledger: nil)
        try exported.write(to: destination.staging)
        destination.swap = { stage, final in
            let result = renamex_np(stage.path, final.path, UInt32(RENAME_SWAP))
            #expect(result == 0)
            if moved { #expect(rename(url.path, copy.path) == 0) }
            #expect(rename(other.path, url.path) == 0)
            return result
        }
        #expect(throws: EditorError.self) { try destination.commitSubtitles(expected: exported) }
        cleanup()
        #expect(try Data(contentsOf: url) == Data("latest".utf8))
        #expect(try Data(contentsOf: moved ? copy : destination.staging) == exported)
        #expect(try Data(contentsOf: fixture.root.appending(path: "cut (previous).srt")) == Data("earlier".utf8))
    }

    @Test func aThirdSaveDuringExportRestoreKeepsAllEditorsFiles() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let file = fixture.root.appending(path: "cut.srt")
        let original = fixture.root.appending(path: "original.srt")
        let prior = Data("prior captions".utf8)
        let second = Data("different save".utf8)
        let third = Data("latest version".utf8)
        let subtitles = Data("my export".utf8)
        try prior.write(to: file)
        var destination = try ExportDestination(url: file, replace: true)
        let cleanup = destination.cleanupAction(ledger: nil)
        try subtitles.write(to: destination.staging)
        destination.beforePublication = {
            try FileManager.default.moveItem(at: file, to: original)
            try second.write(to: file)
        }
        destination.beforeRestore = { try third.write(to: file, options: .atomic) }
        #expect(throws: EditorError.self) { try destination.commitSubtitles(expected: subtitles) }
        cleanup()
        #expect(try Data(contentsOf: file) == third)
        #expect(try Data(contentsOf: original) == prior)
        #expect(try Data(contentsOf: fixture.root.appending(path: "cut (previous).srt")) == second)
    }

    @Test func aReplacementStageIsNeverExportedOrRemovedByCleanup() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let library = try ProjectLibrary(root: fixture.root)
        let file = fixture.root.appending(path: "cut.srt")
        var destination = try ExportDestination(url: file, replace: false)
        let cleanup = destination.cleanupAction(ledger: library.staging)
        let staging = destination.staging
        let text = Data("captions".utf8)
        let other = Data("new data".utf8)
        try text.write(to: staging)
        destination.beforePublication = { try other.write(to: staging, options: .atomic) }
        #expect(throws: EditorError.self) { try destination.commitSubtitles(expected: text) }
        cleanup()
        _ = StagingTicketAge.expire(library.staging)
        _ = library.staging.sweep(media: library.media, unregisteredAge: 0)
        #expect(try Data(contentsOf: staging) == other)
        #expect(!FileManager.default.fileExists(atPath: file.path))
    }

    @Test func unsupportedSwapCannotReplaceAnotherSave() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let file = fixture.root.appending(path: "cut.srt")
        let prior = Data("previous".utf8)
        try prior.write(to: file)
        var destination = try ExportDestination(url: file, replace: true)
        destination.disableSwap = true
        let text = Data("new captions".utf8)
        try text.write(to: destination.staging)
        #expect(throws: EditorError.self) { try destination.commitSubtitles(expected: text) }
        #expect(try Data(contentsOf: file) == prior)
    }

    @Test func destinationRenamedAfterFinalCheckIsNotReplaced() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let manager = FileManager.default
        let target = fixture.root.appending(path: "cut.srt")
        let renamed = fixture.root.appending(path: "cut renamed.srt")
        let prior = Data("prior captions".utf8)
        let newcomer = Data("saved by another app".utf8)
        try prior.write(to: target)
        var destination = try ExportDestination(url: target, replace: true)
        destination.beforePublication = {
            try FileManager.default.moveItem(at: target, to: renamed)
            try newcomer.write(to: target)
        }
        let text = Data("new captions".utf8)
        try text.write(to: destination.staging)
        #expect(throws: EditorError.self) { try destination.commitSubtitles(expected: text) }
        #expect(try Data(contentsOf: target) == newcomer)
        #expect(try Data(contentsOf: renamed) == prior)
        #expect(try Data(contentsOf: destination.staging) == text)
        let entries = try manager.contentsOfDirectory(atPath: fixture.root.path).sorted()
        #expect(entries == [destination.staging.lastPathComponent, "cut renamed.srt", "cut.srt"].sorted())
    }

    /// The exchange succeeds, but the file it displaced cannot be put back. Cleanup must not delete it.
    @Test func interruptedRestoreKeepsTheDisplacedFileAndTheExport() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let library = try ProjectLibrary(root: fixture.root)
        let manager = FileManager.default
        let folder = fixture.root.appending(path: "Exports")
        try manager.createDirectory(at: folder, withIntermediateDirectories: false)
        let target = folder.appending(path: "cut.srt")
        let renamed = folder.appending(path: "cut renamed.srt")
        let prior = Data("prior captions".utf8)
        let newcomer = Data("saved by another app".utf8)
        try prior.write(to: target)
        let cue = CaptionCue(id: UUID(), text: "New", startTime: 0, endTime: 1)
        let text = Data(try SubtitleFile.serialize([cue], as: .srt).utf8)
        defer { _ = chflags(target.path, 0) }
        #expect(throws: EditorError.self) {
            try HardwareExporter.exportSubtitles([cue], to: target, replace: true, ledger: library.staging) {
                $0.beforePublication = {
                    try FileManager.default.moveItem(at: target, to: renamed)
                    try newcomer.write(to: target)
                }
                // A locked file cannot be renamed, so the restoring exchange fails.
                $0.beforeRestore = {
                    guard chflags(target.path, UInt32(UF_IMMUTABLE)) == 0 else { throw EditorError("chflags failed") }
                }
            }
        }
        _ = chflags(target.path, 0)
        #expect(try Data(contentsOf: target) == text)
        #expect(try Data(contentsOf: renamed) == prior)
        let kept = folder.appending(path: "cut (previous).srt")
        #expect((try? Data(contentsOf: kept)) == newcomer)
        let entries = try manager.contentsOfDirectory(atPath: folder.path).sorted()
        #expect(entries == ["cut (previous).srt", "cut renamed.srt", "cut.srt"])
        _ = StagingTicketAge.expire(library.staging)
        _ = library.staging.sweep(media: library.media, unregisteredAge: 0)
        #expect((try? Data(contentsOf: kept)) == newcomer)
    }

    @Test func fileCreatedAtNewDestinationAfterFinalCheckIsKept() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let target = fixture.root.appending(path: "new.srt")
        let newcomer = Data("saved by another app".utf8)
        var destination = try ExportDestination(url: target, replace: false)
        destination.beforePublication = { try newcomer.write(to: target) }
        let text = Data("new captions".utf8)
        try text.write(to: destination.staging)
        #expect(throws: EditorError.self) { try destination.commitSubtitles(expected: text) }
        #expect(try Data(contentsOf: target) == newcomer)
        #expect(try Data(contentsOf: destination.staging) == text)
    }

    @Test func replacementKeepsTheEarlierFileAttributes() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let manager = FileManager.default
        let target = fixture.root.appending(path: "tagged.srt")
        try Data("prior".utf8).write(to: target)
        let created = Date(timeIntervalSince1970: 1_577_836_800)
        try manager.setAttributes([.posixPermissions: 0o640, .creationDate: created], ofItemAtPath: target.path)
        #expect(setxattr(target.path, "user.clipshadows-test", "kept", 4, 0, 0) == 0)
        let cue = CaptionCue(id: UUID(), text: "Replacement", startTime: 0, endTime: 1)
        try HardwareExporter.exportSubtitles([cue], to: target, replace: true)
        #expect(try Data(contentsOf: target) == Data(try SubtitleFile.serialize([cue], as: .srt).utf8))
        let attributes = try manager.attributesOfItem(atPath: target.path)
        #expect((attributes[.posixPermissions] as? NSNumber)?.intValue == 0o640)
        #expect(attributes[.creationDate] as? Date == created)
        #expect(getxattr(target.path, "user.clipshadows-test", nil, 0, 0, 0) == 4)
        #expect(try manager.contentsOfDirectory(atPath: fixture.root.path) == ["tagged.srt"])
    }

    @Test func aMountMustBelongToTheExpectedImage() throws {
        let folder = StudioTestSpace.root.appending(path: UUID().uuidString)
        let file = folder.appending(path: "test.sparseimage")
        let mount = folder.appending(path: "mount")
        let other = folder.appending(path: "other")
        let info = try PropertyListSerialization.data(fromPropertyList: ["images": [
            ["image-path": file.path, "system-entities": [["dev-entry": "synthetic"], ["mount-point": mount.path]]],
            ["image-path": other.path, "system-entities": [["mount-point": other.path]]]
        ]], format: .binary, options: 0)
        #expect(DiskImage.matches(info, file: file, mount: mount))
        #expect(!DiskImage.matches(info, file: file, mount: other))
        #expect(!DiskImage.matches(info, file: other, mount: mount))
        #expect(!DiskImage.matches(Data(), file: file, mount: mount))

        // hdiutil reports /private/var for a folder the test calls /var.
        try FileManager.default.createDirectory(at: mount, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try Data().write(to: file)
        let link = folder.appending(path: "link")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: folder)
        let real = try PropertyListSerialization.data(fromPropertyList: ["images": [
            ["image-path": DiskImage.realPath(file), "system-entities": [["mount-point": DiskImage.realPath(mount)]]]
        ]], format: .binary, options: 0)
        for name in [folder, link] {
            #expect(DiskImage.matches(real, file: name.appending(path: "test.sparseimage"), mount: name.appending(path: "mount")))
        }
        #expect(DiskImage.realPath(FileManager.default.temporaryDirectory).hasPrefix("/private/"))
        #expect(!DiskImage.matches(real, file: file, mount: link))

        // What `hdiutil attach` printed is enough to eject it, wherever it mounted.
        let attached = try PropertyListSerialization.data(fromPropertyList: ["system-entities": [
            ["dev-entry": "/dev/disk90"], ["dev-entry": "/dev/disk90s1", "mount-point": "/Volumes/Elsewhere"]
        ]], format: .xml, options: 0)
        #expect(DiskImage.devices(attached) == ["/dev/disk90s1"])
        #expect(DiskImage.devices(Data()) == [])
    }

    /// Manual only. Mounting images may prompt for administrator authorization.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["CS_DISK_IMAGE_TESTS"] == "1"), arguments: ["APFS", "ExFAT"])
    func volumeDetachedAfterFinalCheckKeepsThePriorExport(_ format: String) throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let image = try DiskImage(in: fixture.root, format: format)
        var mounted = try image.attach()
        defer { mounted.cleanUp() }
        var volume = mounted.url
        let target = volume.appending(path: "cut.srt")
        let prior = Data("prior captions".utf8)
        try prior.write(to: target)
        // On volumes without atomic exchange, replacing an existing file is
        // correctly refused before publication. Disconnect during Save As instead.
        let supportsSwap = try volume.resourceValues(forKeys: [.volumeSupportsSwapRenamingKey])
            .volumeSupportsSwapRenaming == true
        let output = supportsSwap ? target : volume.appending(path: "new.srt")
        var destination = try ExportDestination(url: output, replace: supportsSwap)
        let text = Data("new captions".utf8)
        try text.write(to: destination.staging)
        let firstMount = mounted
        destination.beforePublication = { try firstMount.detach() }
        #expect(throws: (any Error).self) { try destination.commitSubtitles(expected: text) }
        try #require(!firstMount.isCurrent)
        mounted = try image.attach()
        volume = mounted.url
        let reattached = volume.appending(path: "cut.srt")
        #expect(try Data(contentsOf: reattached) == prior)
        #expect(!FileManager.default.fileExists(atPath: volume.appending(path: "new.srt").path))
        let stage = volume.appending(path: destination.staging.lastPathComponent)
        #expect(try Data(contentsOf: stage) == text)
    }

    /// Detaches a generated APFS image between the exchange and the restore. Set CS_DISK_IMAGE_TESTS=1 to run.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["CS_DISK_IMAGE_TESTS"] == "1"))
    func volumeDetachedDuringRestoreKeepsBothFiles() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let library = try ProjectLibrary(root: fixture.root)
        let image = try DiskImage(in: fixture.root, format: "APFS")
        var mounted = try image.attach()
        defer { mounted.cleanUp() }
        var volume = mounted.url
        let target = volume.appending(path: "cut.srt")
        let renamed = volume.appending(path: "cut renamed.srt")
        let prior = Data("prior captions".utf8)
        let newcomer = Data("saved by another app".utf8)
        try prior.write(to: target)
        let cue = CaptionCue(id: UUID(), text: "New", startTime: 0, endTime: 1)
        let text = Data(try SubtitleFile.serialize([cue], as: .srt).utf8)
        let firstMount = mounted
        var staging = ""
        #expect(throws: (any Error).self) {
            try HardwareExporter.exportSubtitles([cue], to: target, replace: true, ledger: library.staging) {
                staging = $0.staging.lastPathComponent
                $0.beforePublication = {
                    try FileManager.default.moveItem(at: target, to: renamed)
                    try newcomer.write(to: target)
                }
                $0.beforeRestore = { try firstMount.detach() }
            }
        }
        try #require(!firstMount.isCurrent)
        mounted = try image.attach()
        volume = mounted.url
        // The next launch sweeps registrations whose owner has exited.
        _ = StagingTicketAge.expire(library.staging)
        _ = library.staging.sweep(media: library.media, unregisteredAge: 0)
        #expect(try Data(contentsOf: volume.appending(path: "cut.srt")) == text)
        #expect(try Data(contentsOf: volume.appending(path: "cut renamed.srt")) == prior)
        let survivors = try FileManager.default.contentsOfDirectory(at: volume, includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent == staging || $0.lastPathComponent == "cut (previous).srt" }
        #expect(survivors.compactMap { try? Data(contentsOf: $0) } == [newcomer])
    }

    /// Times repeated confirmed subtitle replacements. Set CS_PUBLISH_BENCH=1 to run.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["CS_PUBLISH_BENCH"] == "1"))
    func replacementPublicationTiming() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let target = fixture.root.appending(path: "bench.srt")
        let cue = CaptionCue(id: UUID(), text: "Timing", startTime: 0, endTime: 1)
        try HardwareExporter.exportSubtitles([cue], to: target)
        var samples: [Double] = []
        for _ in 0..<500 {
            let start = ContinuousClock.now
            try HardwareExporter.exportSubtitles([cue], to: target, replace: true)
            let elapsed = ContinuousClock.now - start
            samples.append(Double(elapsed.components.attoseconds) / 1e12 + Double(elapsed.components.seconds) * 1e6)
        }
        samples.sort()
        let total = samples.reduce(0, +) / 1000
        print(String(format: "publish-bench n=500 median=%.1fus p95=%.1fus total=%.1fms",
                     samples[250], samples[475], total))
        #expect(try FileManager.default.contentsOfDirectory(atPath: fixture.root.path) == ["bench.srt"])
    }

    @Test(arguments: [ExportCodecPreset.h264, .hevc, .proRes422HQ])
    func outputHasExpectedTracks(_ codec: ExportCodecPreset) async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let red = try await fixture.video("shot", color: .red, frames: 12)
        let sound = try fixture.tone("tone", duration: 0.4)
        var project = ClipProject()
        project.mediaPool = [red, sound]
        project.append(red)
        project.append(sound)
        let url = fixture.root.appending(path: "edited." + codec.fileExtension)
        let canvas: CanvasPreset = codec == .hevc ? .uhd4K16x9 : .square1x1
        let fps: FrameRatePreset = codec == .hevc ? .fps60 : .fps30
        try await HardwareExporter.export(project: project, resolveURL: fixture.resolver(project),
                                          codec: codec, canvas: canvas, fps: fps, destinationURL: url) { _, _ in }
        let movie = AVURLAsset(url: url)
        let video = try await movie.loadTracks(withMediaType: .video)
        let audio = try await movie.loadTracks(withMediaType: .audio)
        let track = try #require(video.first)
        let size = try await track.load(.naturalSize)
        let rate = try await track.load(.nominalFrameRate)
        let duration = try await movie.load(.duration)
        #expect(size == canvas.size)
        #expect(abs(Double(rate) - Double(fps.rawValue)) < 0.01)
        #expect(abs(duration.seconds - 0.4) < 0.04)
        #expect(audio.count == 1)
        let formats = try await track.load(.formatDescriptions)
        let types: [ExportCodecPreset: FourCharCode] = [.h264: kCMVideoCodecType_H264,
            .hevc: kCMVideoCodecType_HEVC, .proRes422HQ: kCMVideoCodecType_AppleProRes422HQ]
        #expect(formats.first?.mediaSubType.rawValue == types[codec])
        let result = try await AVAssetImageGenerator(asset: movie).image(at: .zero)
        #expect(RenderTests.pixel(CIImage(cgImage: result.image), x: 100, y: 100)[0] > 220)
    }

    @Test(arguments: [ExportCodecPreset.h264, .proRes422HQ])
    func pictureOnlyMoviesCarryASilentStereoTrack(codec: ExportCodecPreset) async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let red = try fixture.still("red", color: .red)
        var draft = ClipProject()
        draft.mediaPool = [red]
        draft.append(red)
        let p = draft
        #expect(codec.expectsAudio)
        let url = fixture.root.appending(path: "silent.\(codec.fileExtension)")
        try await HardwareExporter.export(project: p, resolveURL: fixture.resolver(p), codec: codec,
                                          canvas: .square1x1, fps: .fps30, destinationURL: url) { _, _ in }
        let movie = AVURLAsset(url: url)
        let track = try #require(try await movie.loadTracks(withMediaType: .audio).first)
        let format = try #require(try await track.load(.formatDescriptions).first)
        let stream = try #require(format.audioStreamBasicDescription)
        #expect(stream.mChannelsPerFrame == 2 && stream.mSampleRate == 48_000)
        #expect(abs(try await track.load(.timeRange).duration.seconds - 2) < 0.03)
        let level = try await AudioAnalysis.scan(url, start: 0, end: 2, waveformOnly: true)
        #expect(!level.peaks.isEmpty && level.peaks.allSatisfy { $0 < 0.001 })
        // Callers can still ask for a picture-only movie.
        let bare = fixture.root.appending(path: "bare.\(codec.fileExtension)")
        try await HardwareExporter.export(project: p, resolveURL: fixture.resolver(p), codec: codec,
                                          canvas: .square1x1, fps: .fps30, destinationURL: bare,
                                          includeSilentAudio: false) { _, _ in }
        #expect(try await AVURLAsset(url: bare).loadTracks(withMediaType: .audio).isEmpty)
    }

    @Test func captionsCanBeBurnedInOrOmittedWithoutChangingDuration() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        var project = ClipProject()
        project.captions = [CaptionCue(id: UUID(), text: "HELLO", startTime: 0, endTime: 0.25,
                                       style: .cleanBox, yPosition: 0.5)]
        for burn in [true, false] {
            let url = fixture.root.appending(path: burn ? "title.mp4" : "clean.mp4")
            try await HardwareExporter.export(project: project, resolveURL: { _ in nil }, codec: .h264,
                                              canvas: .square1x1, fps: .fps24, destinationURL: url,
                                              burnCaptions: burn) { _, _ in }
            let asset = AVURLAsset(url: url)
            let duration = try await asset.load(.duration)
            #expect(abs(duration.seconds - 0.25) < 0.01)
            let shot = try await AVAssetImageGenerator(asset: asset).image(at: .zero)
            let image = CIImage(cgImage: shot.image)
            let maximum = image.applyingFilter("CIAreaMaximum", parameters: [kCIInputExtentKey: CIVector(cgRect: image.extent)])
            let brightness = RenderTests.pixel(maximum, x: 0, y: 0)[0]
            #expect(burn ? brightness > 200 : brightness < 20)
        }
    }

    @Test(arguments: [0.0, 0.1, 0.5, 0.99, 0.995]) func cancellationPreservesAnExistingMovie(at threshold: Double) async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let red = try fixture.still("red", color: .red)
        var project = ClipProject()
        project.mediaPool = [red]
        project.append(red)
        let url = fixture.root.appending(path: "final.mp4")
        let before = Data("original".utf8)
        try before.write(to: url)
        let source = project
        let operation = Task {
            try await HardwareExporter.export(project: source, resolveURL: fixture.resolver(source), codec: .h264,
                                              canvas: .hd1080p16x9, fps: .fps30, destinationURL: url, replace: true) { p, _ in
                if p >= threshold { withUnsafeCurrentTask { $0?.cancel() } }
            }
        }
        await #expect(throws: CancellationError.self) { try await operation.value }
        #expect(try Data(contentsOf: url) == before)
        #expect(try FileManager.default.contentsOfDirectory(atPath: fixture.root.path).sorted() == ["final.mp4", "red.png"])
    }

    /// A reader that never delivers a frame blocked the export forever: Cancel did nothing and the
    /// two-minute stall check never ran. Both now end the export promptly and leave nothing behind.
    @Test(arguments: [false, true]) func stalledReaderEndsByWatchdogOrCancel(cancel: Bool) async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let cue = CaptionCue(id: UUID(), text: "HOLD", startTime: 0, endTime: 1, style: .cleanBox, yPosition: 0.5)
        var project = ClipProject()
        project.captions = [cue]
        VideoCompositor.heldCaptions.withLock { _ = $0.insert(cue.id) }
        defer { VideoCompositor.heldCaptions.withLock { _ = $0.remove(cue.id) } }
        let url = fixture.root.appending(path: "held.mp4")
        let source = project
        let clock = ContinuousClock()
        let began = clock.now
        let operation = Task {
            try await HardwareExporter.export(project: source, resolveURL: { _ in nil }, codec: .h264, canvas: .square1x1,
                                              fps: .fps24, destinationURL: url,
                                              stallLimit: cancel ? .seconds(600) : .seconds(2)) { _, _ in }
        }
        if cancel {
            try await Task.sleep(for: .seconds(1))
            operation.cancel()
            await #expect(throws: CancellationError.self) { try await operation.value }
        } else {
            do {
                try await operation.value
                Issue.record("An export whose frames are all held cannot finish.")
            } catch {
                #expect((error as? EditorError)?.errorDescription?.contains("stopped responding") == true, "\(error)")
            }
        }
        #expect(began.duration(to: clock.now) < .seconds(20))
        #expect(try FileManager.default.contentsOfDirectory(atPath: fixture.root.path).isEmpty)
    }

    @Test func successfulExportReplacesOnlyWhenConfirmed() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let media = try await fixture.video("footage", color: .blue, frames: 6)
        var p = ClipProject()
        p.mediaPool = [media]
        p.append(media)
        let url = fixture.root.appending(path: "final.mp4")
        try Data("prior".utf8).write(to: url)
        let project = p
        await #expect(throws: EditorError.self) {
            try await HardwareExporter.export(project: project, resolveURL: fixture.resolver(project),
                                              codec: .h264, canvas: .socialVertical9x16, fps: .fps30, destinationURL: url) { _, _ in }
        }
        #expect(try String(contentsOf: url, encoding: .utf8) == "prior")
        try await HardwareExporter.export(project: project, resolveURL: fixture.resolver(project),
                                          codec: .h264, canvas: .socialVertical9x16, fps: .fps30, destinationURL: url, replace: true) { _, _ in }
        let asset = AVURLAsset(url: url)
        // Footage without sound now carries a silent stereo track (pass 030).
        let tracks = try await asset.loadTracks(withMediaType: .audio)
        #expect(tracks.count == 1)
        #expect(try await asset.load(.duration).seconds > 0.1)
    }

    @Test(arguments: ["empty", "redirected", "directory"])
    func incompleteStageCannotReplaceAnExistingMovie(_ kind: String) throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let movie = fixture.root.appending(path: "retained.mp4")
        let before = Data("prior movie".utf8)
        try before.write(to: movie)
        let export = try ExportDestination(url: movie, replace: true)
        switch kind {
        case "empty":
            try Data().write(to: export.staging)
        case "directory":
            try FileManager.default.createDirectory(at: export.staging, withIntermediateDirectories: false)
        default:
            let other = fixture.root.appending(path: "other.mp4")
            try Data("unrelated".utf8).write(to: other)
            try FileManager.default.createSymbolicLink(at: export.staging, withDestinationURL: other)
        }
        #expect(throws: EditorError.self) { try export.commit() }
        #expect(try Data(contentsOf: movie) == before)
    }

    @Test func headerOnlyMovieCannotReplacePriorExport() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let url = fixture.root.appending(path: "retained.mp4")
        let prior = Data("retained".utf8)
        try prior.write(to: url)
        let export = try ExportDestination(url: url, replace: true)
        try Data([0, 0, 0, 12, 102, 116, 121, 112, 105, 115, 111, 109]).write(to: export.staging)
        #expect(throws: EditorError.self) { try export.commit() }
        await #expect(throws: (any Error).self) {
            try await export.commitMovie(expectedSize: CGSize(width: 640, height: 480), duration: 1,
                                         frameRate: 30, requiresAudio: false)
        }
        #expect(try Data(contentsOf: url) == prior)
    }

    @Test func stageSwapAfterValidationIsRejected() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let url = fixture.root.appending(path: "original.mp4")
        let export = try ExportDestination(url: url, replace: false)
        try Data("first".utf8).write(to: export.staging)
        let snapshot = try ExportDestination.metadata(at: export.staging)
        try Data("other".utf8).write(to: export.staging, options: .atomic)
        #expect(throws: EditorError.self) { try export.commit(verified: snapshot) }
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func lateMovieAndSubtitleConflictsPreserveTheNewerFile() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let movie = fixture.root.appending(path: "cut.mp4")
        try Data("old".utf8).write(to: movie)
        let export = try ExportDestination(url: movie, replace: true)
        try Data("rendered".utf8).write(to: export.staging)
        let verified = try ExportDestination.metadata(at: export.staging)
        let newer = Data("another editor wrote this".utf8)
        try newer.write(to: movie, options: .atomic)
        #expect(throws: EditorError.self) { try export.commit(verified: verified) }
        #expect(try Data(contentsOf: movie) == newer)
        let url = ExportDestination.available(fixture.root.appending(path: "cut.srt"))
        try newer.write(to: url)
        let cue = CaptionCue(id: UUID(), text: "Example", startTime: 0, endTime: 1)
        #expect(throws: (any Error).self) { try HardwareExporter.exportSubtitles([cue], to: url) }
        #expect(try Data(contentsOf: url) == newer)
    }

    @Test func rejectsUnverifiedSubtitleReplacement() throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        for ext in ["srt", "vtt"] {
            let url = fixture.root.appending(path: "keep.\(ext)")
            let original = Data("prior".utf8)
            try original.write(to: url)
            let export = try ExportDestination(url: url, replace: true)
            try Data("wrong".utf8).write(to: export.staging)
            #expect(throws: EditorError.self) { try export.commit() }
            let expected = Data("right".utf8)
            #expect(throws: EditorError.self) { try export.commitSubtitles(expected: expected) }
            #expect(try Data(contentsOf: url) == original)
            try expected.write(to: export.staging)
            try export.commitSubtitles(expected: expected)
            #expect(try Data(contentsOf: url) == expected)
        }
    }
}

/// Makes every registration look as if its owner exited, as at the next launch.
enum StagingTicketAge {
    static func expire(_ ledger: StagingLedger) -> Int {
        let records = (try? FileManager.default.contentsOfDirectory(at: ledger.directory, includingPropertiesForKeys: nil)) ?? []
        var changed = 0
        for record in records where record.pathExtension == "json" {
            guard let data = try? Data(contentsOf: record),
                  var entry = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { continue }
            entry["started"] = 1
            if let updated = try? JSONSerialization.data(withJSONObject: entry), (try? updated.write(to: record)) != nil {
                changed += 1
            }
        }
        return changed
    }
}
