import AVFoundation
import Foundation
import StudioKit

/// Validate and finish a sibling file before replacing an approved destination.
/// A batch export never replaces an existing item.
struct ExportDestination {
    let final: URL
    let staging: URL
    private let existing: SaveVersion?
    private let folder: SaveDirectory
    /// Test seam. Runs after the last check and immediately before publication.
    var disableSwap = false
    var beforePublication: (@Sendable () throws -> Void)?
    var swap: (@Sendable (URL, URL) -> Int32)?
    /// Test seam. Runs after the exchange and before a file that is not the earlier export is put back.
    var beforeRestore: (@Sendable () throws -> Void)?
    private let publication = StagingLedger.Publication()

    static func metadata(at url: URL) throws -> SaveVersion {
        guard let data = try? SaveVersion(at: url) else {
            throw EditorError("Choose a regular file as the export destination.")
        }
        return data
    }

    init(url: URL, replace: Bool) throws {
        final = url
        guard let original = try? SaveDirectory(containing: url) else {
            throw EditorError("Reconnect the export folder or choose another destination.")
        }
        folder = original
        let fm = FileManager.default
        if fm.fileExists(atPath: url.path) {
            guard replace else { throw EditorError("A file named “\(url.lastPathComponent)” already exists. Choose another name or folder.") }
            existing = try Self.metadata(at: url)
        } else {
            existing = nil
        }
        let suffix = url.pathExtension.lowercased()
        let ext = ["mov", "mp4", "srt", "vtt"].contains(suffix) ? ".\(suffix)" : ""
        staging = url.deletingLastPathComponent().appendingPathComponent(".clipshadows-\(UUID())\(ext)")
    }

    func commitMovie(expectedSize: CGSize, duration: Double, frameRate: Int, requiresAudio: Bool) async throws {
        try Task.checkCancellation()
        let snapshot = try Self.metadata(at: staging)
        let asset = AVURLAsset(url: staging)
        let tracks = try await asset.loadTracks(withMediaType: .video)
        let renderedLength = try await asset.load(.duration)
        guard let track = tracks.first, try await track.load(.naturalSize) == expectedSize,
              abs(renderedLength.seconds - duration) <= 1.0 / Double(frameRate) + 0.01 else {
            throw EditorError("The finished movie has the wrong size or length, so it was not saved. Export again or try another format.")
        }
        if requiresAudio, try await asset.loadTracks(withMediaType: .audio).isEmpty {
            throw EditorError("The finished movie has no sound, so it was not saved. Export again or try another format.")
        }
        let range = try await track.load(.timeRange)
        guard abs(range.duration.seconds - duration) <= 1.0 / Double(frameRate) + 0.01 else {
            throw EditorError("The picture ended too early, so the movie was not saved. Export again or try another format.")
        }
        let tolerance = CMTime(value: 1, timescale: CMTimeScale(frameRate))
        let last = CMTimeMaximum(range.start, range.end - CMTimeMultiplyByFloat64(tolerance, multiplier: 0.5))
        let generator = AVAssetImageGenerator(asset: asset)
        generator.requestedTimeToleranceBefore = tolerance
        generator.requestedTimeToleranceAfter = .zero
        do {
            _ = try await generator.image(at: last)
        } catch {
            try Task.checkCancellation()
            throw EditorError("The last video frame could not be read. Your previous export is unchanged. Export again or try another format.")
        }
        try commit(verified: snapshot)
    }

    func commitSubtitles(expected: Data) throws {
        try Task.checkCancellation()
        let snapshot = try Self.metadata(at: staging)
        guard ["srt", "vtt"].contains(final.pathExtension.lowercased()),
              !expected.isEmpty, snapshot.size == expected.count else {
            throw EditorError("Check the subtitle file and its extension before saving.")
        }
        let handle = try FileHandle(forReadingFrom: staging)
        defer { try? handle.close() }
        guard try handle.read(upToCount: expected.count + 1) == expected else {
            throw EditorError("The subtitle file changed during export. Export again.")
        }
        try commit(verified: snapshot)
    }

    func commit(verified: SaveVersion? = nil) throws {
        try Task.checkCancellation()
        guard let verified else { throw EditorError("Check the export before saving it.") }
        guard verified.size > 0 else { throw EditorError("The export is empty. Try exporting again.") }
        guard (try? SaveDirectory(containing: final)) == folder else {
            throw EditorError("The destination folder changed. Reconnect the original folder and export again.")
        }
        guard try Self.metadata(at: staging) == verified else {
            publication.keep()
            throw EditorError("The export changed during validation. Export again.")
        }
        if let existing {
            guard try Self.metadata(at: final) == existing else {
                throw EditorError("The destination changed during export. Choose another file.")
            }
            guard !disableSwap else { throw EditorError("Choose a new file name on this volume.") }
            try FilePublication.inheritMetadata(from: final, to: staging)
        }
        try publication.prepare()
        try beforePublication?()
        guard let current = try? Self.metadata(at: staging), current.isSameFile(as: verified) else {
            publication.keep()
            throw EditorError("The staged export changed. Check the destination before saving again.")
        }
        do {
            if let existing {
                try folder.replace(staging, withVersion: verified, at: final, expecting: existing,
                                   swap: swap, beforeRestore: beforeRestore)
            } else {
                try folder.publish(staging, to: final)
            }
            // Publication consumed the stage. A later occupant is never ours.
            publication.keep()
        } catch let conflict as SaveDirectory.Conflict {
            publication.keep()
            throw EditorError(conflict.detail)
        } catch let error as POSIXError where error.code == .ENOTSUP || error.code == .EINVAL {
            throw EditorError("This volume cannot safely replace an existing export. Choose a new file name.")
        } catch let error as CocoaError where error.code == .fileWriteFileExists {
            throw EditorError("The destination changed during export. Choose another file.")
        }
    }

    /// Removes the staging item after export unless it holds a file ClipShadows must keep.
    func cleanupAction(ledger: StagingLedger?) -> @Sendable () -> Void {
        StagingLedger.cleanupAction(for: staging, ledger: ledger, publication: publication)
    }

    static func available(_ url: URL) -> URL { FilePublication.available(url) }
}

enum HardwareExporter {
    static func targetBitrate(canvas: CanvasPreset, fps: FrameRatePreset) -> Int {
        let pixels = canvas.size.width * canvas.size.height
        let is4K = pixels >= 3840 * 2000
        return is4K ? (fps == .fps60 ? 55_000_000 : 38_000_000) : (fps == .fps60 ? 22_000_000 : 14_000_000)
    }

    nonisolated static func export(
        project: ClipProject,
        resolveURL: @escaping @Sendable (UUID) -> URL?,
        codec: ExportCodecPreset,
        canvas: CanvasPreset,
        fps: FrameRatePreset,
        destinationURL: URL,
        replace: Bool = false,
        burnCaptions: Bool = true,
        range: Range<Double>? = nil,
        ledger: StagingLedger? = nil,
        includeSilentAudio: Bool? = nil,
        stallLimit: Duration = .seconds(120),
        onProgress: @escaping @Sendable (Double, String) -> Void
    ) async throws {
        do {
            try await render(project: project, resolveURL: resolveURL, codec: codec, canvas: canvas, fps: fps,
                             destinationURL: destinationURL, replace: replace, burnCaptions: burnCaptions, range: range,
                             ledger: ledger, includeSilentAudio: includeSilentAudio, stallLimit: stallLimit,
                             onProgress: onProgress)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw ExportFailure.explain(error, destination: destinationURL)
        }
    }

    private nonisolated static func render(
        project: ClipProject, resolveURL: @escaping @Sendable (UUID) -> URL?, codec: ExportCodecPreset,
        canvas: CanvasPreset, fps: FrameRatePreset, destinationURL: URL, replace: Bool, burnCaptions: Bool,
        range: Range<Double>?, ledger: StagingLedger?, includeSilentAudio: Bool?, stallLimit: Duration,
        onProgress: @escaping @Sendable (Double, String) -> Void
    ) async throws {
        try Task.checkCancellation()
        var range = range
        if let marked = range {
            guard marked.lowerBound >= 0, marked.upperBound <= project.totalDuration + 0.00001,
                  !marked.isEmpty else { throw EditorError("Choose an export range inside the project.") }
            // Marks follow the project rate. Deliver whole frames of the export rate.
            guard let snapped = ExportRange.snap(marked, fps: fps.rawValue, duration: project.totalDuration) else {
                throw EditorError("This export range is too short. Mark at least one frame.")
            }
            range = snapped
        }
        let destination = try ExportDestination(url: destinationURL, replace: replace)
        let cleanup = destination.cleanupAction(ledger: ledger)
        defer { cleanup() }
        onProgress(0.02, "Preparing timeline…")
        var exportProject = project
        exportProject.canvas = canvas
        exportProject.fps = fps
        let built = try await CompositionBuilder.build(project: exportProject, resolveURL: resolveURL,
            renderSizeOverride: canvas.size, window: range, burnCaptions: burnCaptions)

        try Task.checkCancellation()
        let duration = try await built.composition.load(.duration)
        let start = range.map { CompositionBuilder.time($0.lowerBound) } ?? .zero
        let end = range.map { min(duration, CompositionBuilder.time($0.upperBound)) } ?? duration
        let totalDur = (end - start).seconds
        guard totalDur > 0 else { throw EditorError("This export range is too short. Mark at least one frame.") }
        try ExportFailure.checkSpace(at: destination.staging.deletingLastPathComponent(),
                                     needs: ExportFailure.estimatedBytes(codec: codec, canvas: canvas, fps: fps, seconds: totalDur))
        let fileType: AVFileType = (codec == .proRes422HQ) ? .mov : .mp4
        let writer = try AVAssetWriter(outputURL: destination.staging, fileType: fileType)
        let reader = try AVAssetReader(asset: built.composition)
        reader.timeRange = CMTimeRange(start: start, end: end)

        // Video output from Metal-graded AVVideoComposition
        let videoReadSettings: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]
        let videoOutput = AVAssetReaderVideoCompositionOutput(
            videoTracks: try await built.composition.loadTracks(withMediaType: .video),
            videoSettings: videoReadSettings
        )
        videoOutput.videoComposition = built.videoComposition
        videoOutput.alwaysCopiesSampleData = false
        guard reader.canAdd(videoOutput) else { throw EditorError("The timeline picture can’t be prepared for export. Restart Shadow Studio, then export again.") }
        reader.add(videoOutput)

        let targetBitrate = Self.targetBitrate(canvas: canvas, fps: fps)

        var videoWriteSettings: [String: Any] = [
            AVVideoWidthKey: Int(canvas.size.width),
            AVVideoColorPropertiesKey: VideoColor.properties,
            AVVideoHeightKey: Int(canvas.size.height)
        ]
        switch codec {
        case .h264:
            videoWriteSettings[AVVideoCodecKey] = AVVideoCodecType.h264
            videoWriteSettings[AVVideoCompressionPropertiesKey] = [
                AVVideoAverageBitRateKey: targetBitrate,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
                AVVideoExpectedSourceFrameRateKey: fps.rawValue
            ]
        case .hevc:
            videoWriteSettings[AVVideoCodecKey] = AVVideoCodecType.hevc
            videoWriteSettings[AVVideoCompressionPropertiesKey] = [
                AVVideoAverageBitRateKey: Int(Double(targetBitrate) * 0.72),
                AVVideoExpectedSourceFrameRateKey: fps.rawValue
            ]
        case .proRes422HQ:
            videoWriteSettings[AVVideoCodecKey] = AVVideoCodecType.proRes422HQ
        }

        let videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoWriteSettings)
        videoInput.expectsMediaDataInRealTime = false
        guard writer.canAdd(videoInput) else { throw EditorError("This Mac can’t encode this size and format. Try another format or a smaller canvas.") }
        writer.add(videoInput)

        // Audio mix output. A marked range may fall entirely outside every sound, for example
        // after the music ends. Such a movie has no audio track rather than failing validation.
        let window = CMTimeRange(start: start, end: end)
        var audioTracks: [AVAssetTrack] = []
        for track in try await built.composition.loadTracks(withMediaType: .audio) {
            let segments = try await track.load(.segments)
            if segments.contains(where: { !$0.isEmpty && !$0.timeMapping.target.intersection(window).isEmpty }) {
                audioTracks.append(track)
            }
        }
        // Blocking reads run on their own queue. See SampleReads for why never on a cooperative thread.
        let reads = SampleReads("export")
        var nextAudio: (() async throws -> CMSampleBuffer?)?
        var audioInput: AVAssetWriterInput?
        let wantsAudio = !audioTracks.isEmpty || (includeSilentAudio ?? codec.expectsAudio)
        if !audioTracks.isEmpty {
            let aOut = AVAssetReaderAudioMixOutput(audioTracks: audioTracks, audioSettings: [
                AVFormatIDKey: kAudioFormatLinearPCM,
                AVSampleRateKey: 48_000,
                AVNumberOfChannelsKey: 2,
                AVLinearPCMBitDepthKey: 16,
                AVLinearPCMIsFloatKey: false,
                AVLinearPCMIsBigEndianKey: false,
                AVLinearPCMIsNonInterleaved: false
            ])
            aOut.audioMix = built.audioMix
            aOut.alwaysCopiesSampleData = false
            guard reader.canAdd(aOut) else { throw EditorError("The timeline sound can’t be prepared for export. Restart Shadow Studio, then export again.") }
            reader.add(aOut)
            nextAudio = { await reads.next(aOut) }
        } else if wantsAudio {
            // Delivery formats expect a stereo track. A picture-only movie or excerpt carries silence.
            var silence = try SilenceSource(from: start, to: end)
            nextAudio = { try silence.next() }
        }
        if wantsAudio {
            let audioWriteSettings: [String: Any] = (codec == .proRes422HQ)
                ? [
                    AVFormatIDKey: kAudioFormatLinearPCM,
                    AVSampleRateKey: 48_000,
                    AVNumberOfChannelsKey: 2,
                    AVLinearPCMBitDepthKey: 24,
                    AVLinearPCMIsFloatKey: false,
                    AVLinearPCMIsBigEndianKey: false,
                    AVLinearPCMIsNonInterleaved: false
                ]
                : [
                    AVFormatIDKey: kAudioFormatMPEG4AAC,
                    AVSampleRateKey: 48_000,
                    AVNumberOfChannelsKey: 2,
                    AVEncoderBitRateKey: 256_000
                ]
            let aIn = AVAssetWriterInput(mediaType: .audio, outputSettings: audioWriteSettings)
            aIn.expectsMediaDataInRealTime = false
            guard writer.canAdd(aIn) else { throw EditorError("The sound can’t be encoded in this format. Try another format.") }
            writer.add(aIn)
            audioInput = aIn
        }

        defer {
            if writer.status == .writing { writer.cancelWriting() }
        }
        guard await reads.start(reader) else {
            try Task.checkCancellation()
            throw reader.error ?? EditorError("The timeline can’t be read. Check that every clip plays in the viewer, then export again.")
        }
        let stall = ReaderWatch(reader: reader, limit: stallLimit, reads: reads,
                                compositor: videoOutput.customVideoCompositor as? VideoCompositor)
        defer { stall.release() }
        try Task.checkCancellation()
        guard writer.startWriting() else { throw writer.error ?? EditorError("The encoder didn’t start. Check the free space, close other video apps, then export again.") }
        writer.startSession(atSourceTime: start)

        // One task owns both streams and waits for each read before asking for the next, so an
        // AVAssetReaderOutput or AVAssetWriterInput is never used from two places at once.
        // The watchdog resumes a pending read independently of AVFoundation.
        // Check why it ended before marking either writer input finished.
        var finishedVideo = false
        var finishedAudio = audioInput == nil
        var frames = 0
        var lastProgress = 0.0
        let stalled = EditorError("The encoder stopped responding. Try another format.")
        try await withTaskCancellationHandler {
            while !finishedVideo || !finishedAudio {
                try Task.checkCancellation()
                if stall.happened { throw stalled }
                guard writer.status == .writing, reader.status != .failed, reader.status != .cancelled else {
                    throw writer.error ?? reader.error ?? EditorError("Encoding stopped unexpectedly. Check the free space, then export again or try another format.")
                }
                var advanced = false
                if !finishedVideo && videoInput.isReadyForMoreMediaData {
                    if let sample = await reads.next(videoOutput) {
                        guard videoInput.append(sample) else { throw writer.error ?? EditorError("A video frame could not be written. Check the free space and the export drive, then export again.") }
                        frames += 1
                        let p = min(0.98, 0.05 + 0.93 * (sample.presentationTimeStamp - start).seconds / totalDur)
                        if p - lastProgress >= 0.005 {
                            lastProgress = p
                            onProgress(p, "Encoding \(canvas.shortLabel)")
                        }
                    } else {
                        try Task.checkCancellation()
                        if stall.happened { throw stalled }
                        finishedVideo = true
                        videoInput.markAsFinished()
                    }
                    advanced = true
                }
                if !finishedAudio, let nextAudio, let audioInput, audioInput.isReadyForMoreMediaData {
                    if let sample = try await nextAudio() {
                        guard audioInput.append(sample) else { throw writer.error ?? EditorError("Some of the sound could not be written. Check the free space and the export drive, then export again.") }
                    } else {
                        try Task.checkCancellation()
                        if stall.happened { throw stalled }
                        finishedAudio = true
                        audioInput.markAsFinished()
                    }
                    advanced = true
                }
                if advanced {
                    stall.progressed()
                } else {
                    try await Task.sleep(for: .milliseconds(2))
                }
            }
        } onCancel: {
            stall.release()
        }
        try Task.checkCancellation()
        if stall.happened { throw stalled }
        guard reader.status == .completed, frames > 0 else {
            throw reader.error ?? EditorError("The timeline did not produce a complete video. Check that every clip plays in the viewer, then export again.")
        }
        try Task.checkCancellation()
        onProgress(0.99, "Finishing movie…")
        try Task.checkCancellation()
        writer.endSession(atSourceTime: end)
        await writer.finishWriting()
        guard writer.status == .completed else {
            throw writer.error ?? EditorError("The movie could not be finished. Check the free space and the export drive, then export again.")
        }

        onProgress(0.995, "Checking movie…")
        try Task.checkCancellation()
        try await destination.commitMovie(expectedSize: canvas.size, duration: totalDur,
                                          frameRate: fps.rawValue, requiresAudio: audioInput != nil)
        onProgress(1.0, "Movie saved")
    }

    nonisolated static func exportSubtitles(_ captions: [CaptionCue], as format: SubtitleFile.Format = .srt,
                                            to url: URL, replace: Bool = false, ledger: StagingLedger? = nil,
                                            prepare: (inout ExportDestination) -> Void = { _ in }) throws {
        var destination = try ExportDestination(url: url, replace: replace)
        prepare(&destination) // Test seam.
        let cleanup = destination.cleanupAction(ledger: ledger)
        defer { cleanup() }
        let text = try SubtitleFile.serialize(captions, as: format)
        let data = Data(text.utf8)
        try data.write(to: destination.staging, options: .withoutOverwriting)
        try destination.commitSubtitles(expected: data)
    }
}

/// Silent 48 kHz 16-bit stereo PCM in tenth-of-a-second buffers, timed from `start` to `end`.
struct SilenceSource {
    static let rate: Int32 = 48_000
    private let format: CMAudioFormatDescription
    private let start: CMTime
    private let total: Int64
    private var written: Int64 = 0

    init(from start: CMTime, to end: CMTime) throws {
        var description = AudioStreamBasicDescription(
            mSampleRate: Double(Self.rate), mFormatID: kAudioFormatLinearPCM,
            mFormatFlags: kLinearPCMFormatFlagIsSignedInteger | kLinearPCMFormatFlagIsPacked,
            mBytesPerPacket: 4, mFramesPerPacket: 1, mBytesPerFrame: 4, mChannelsPerFrame: 2,
            mBitsPerChannel: 16, mReserved: 0)
        var format: CMAudioFormatDescription?
        guard CMAudioFormatDescriptionCreate(allocator: kCFAllocatorDefault, asbd: &description, layoutSize: 0, layout: nil,
                                             magicCookieSize: 0, magicCookie: nil, extensions: nil,
                                             formatDescriptionOut: &format) == noErr, let format else {
            throw EditorError("The silent sound track can’t be prepared. Restart Shadow Studio, then export again.")
        }
        self.format = format
        self.start = start
        total = max(0, Int64(((end - start).seconds * Double(Self.rate)).rounded()))
    }

    mutating func next() throws -> CMSampleBuffer? {
        let count = min(Int64(Self.rate / 10), total - written)
        guard count > 0 else { return nil }
        let bytes = Int(count) * 4
        var block: CMBlockBuffer?
        guard CMBlockBufferCreateWithMemoryBlock(allocator: kCFAllocatorDefault, memoryBlock: nil, blockLength: bytes,
                                                 blockAllocator: kCFAllocatorDefault, customBlockSource: nil,
                                                 offsetToData: 0, dataLength: bytes, flags: kCMBlockBufferAssureMemoryNowFlag,
                                                 blockBufferOut: &block) == noErr, let block,
              CMBlockBufferFillDataBytes(with: 0, blockBuffer: block, offsetIntoDestination: 0, dataLength: bytes) == noErr else {
            throw EditorError("The silent sound track can’t be prepared. Restart Shadow Studio, then export again.")
        }
        var sample: CMSampleBuffer?
        let time = start + CMTime(value: written, timescale: Self.rate)
        guard CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: kCFAllocatorDefault, dataBuffer: block,
                                                                   formatDescription: format, sampleCount: CMItemCount(count),
                                                                   presentationTimeStamp: time, packetDescriptions: nil,
                                                                   sampleBufferOut: &sample) == noErr, let sample else {
            throw EditorError("The silent sound track can’t be prepared. Restart Shadow Studio, then export again.")
        }
        written += count
        return sample
    }
}

/// Plain-language explanations for the failures people can act on.
enum ExportFailure {
    static func isOutOfSpace(_ error: Error) -> Bool {
        chain(error).contains { e in
            (e.domain == NSCocoaErrorDomain && e.code == NSFileWriteOutOfSpaceError)
                || (e.domain == NSPOSIXErrorDomain && (e.code == Int(ENOSPC) || e.code == Int(EDQUOT)))
                || (e.domain == AVFoundationErrorDomain && e.code == AVError.Code.diskFull.rawValue)
        }
    }

    static func isNoPermission(_ error: Error) -> Bool {
        chain(error).contains { e in
            (e.domain == NSCocoaErrorDomain && (e.code == NSFileWriteNoPermissionError || e.code == NSFileReadNoPermissionError))
                || (e.domain == NSPOSIXErrorDomain && (e.code == Int(EACCES) || e.code == Int(EPERM)))
        }
    }

    static func isReadOnly(_ error: Error) -> Bool {
        chain(error).contains { e in
            (e.domain == NSCocoaErrorDomain && e.code == NSFileWriteVolumeReadOnlyError)
                || (e.domain == NSPOSIXErrorDomain && e.code == Int(EROFS))
        }
    }

    static func isMissing(_ error: Error) -> Bool {
        chain(error).contains { e in
            (e.domain == NSCocoaErrorDomain && (e.code == NSFileNoSuchFileError || e.code == NSFileReadNoSuchFileError))
                || (e.domain == NSPOSIXErrorDomain && e.code == Int(ENOENT))
        }
    }

    private static func chain(_ error: Error) -> [NSError] {
        var result: [NSError] = []
        var next: NSError? = error as NSError
        while let current = next, result.count < 8 {
            result.append(current)
            next = current.userInfo[NSUnderlyingErrorKey] as? NSError
        }
        return result
    }

    static func volumeName(for url: URL) -> String {
        var probe = url
        while !FileManager.default.fileExists(atPath: probe.path), probe.pathComponents.count > 1 {
            probe = probe.deletingLastPathComponent()
        }
        return (try? probe.resourceValues(forKeys: [.volumeLocalizedNameKey]).volumeLocalizedName) ?? "the disk"
    }

    static func explain(_ error: Error, destination: URL) -> EditorError {
        let folder = destination.deletingLastPathComponent()
        if isOutOfSpace(error) {
            return EditorError("There isn’t enough free space on “\(volumeName(for: folder))”. Free up space or choose another location, then export again. No partial file was left behind.")
        }
        if !FileManager.default.fileExists(atPath: folder.path) {
            return EditorError("The folder “\(folder.lastPathComponent)” is no longer available. It may have been moved, renamed or disconnected. Choose another location and export again.")
        }
        if isNoPermission(error) {
            return EditorError("Shadow Studio can’t write to “\(folder.lastPathComponent)”. Choose a folder you can change, such as Movies.")
        }
        if let error = error as? EditorError { return error }
        return EditorError("The movie couldn’t be finished. \(EditorError.sentence(error)) Your project is unchanged. Export again or try another format.")
    }

    /// Average delivery size with a 10 percent container margin. ProRes 422 HQ uses Apple's
    /// published target of about 220 Mb/s for 1080p at 30 fps, scaled by pixels and frame rate.
    static func estimatedBytes(codec: ExportCodecPreset, canvas: CanvasPreset, fps: FrameRatePreset, seconds: Double) -> Int64 {
        let pixels = canvas.size.width * canvas.size.height
        let target = Double(HardwareExporter.targetBitrate(canvas: canvas, fps: fps))
        let video: Double
        switch codec {
        case .h264: video = target
        case .hevc: video = target * 0.72
        case .proRes422HQ: video = 220_000_000 * Double(pixels) / (1920 * 1080) * Double(fps.rawValue) / 30
        }
        let audio = codec == .proRes422HQ ? 2_304_000.0 : 256_000
        return Int64((video + audio) / 8 * max(0, seconds) * 1.1)
    }

    static func available(at folder: URL) -> Int64? {
        let values = try? folder.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey])
        if let important = values?.volumeAvailableCapacityForImportantUsage, important > 0 { return important }
        return values?.volumeAvailableCapacity.map(Int64.init)
    }

    /// Tests turn the estimate off to reach a disk that fills up during encoding.
    @TaskLocal static var skipsSpaceCheck = false

    /// Fail before encoding when the volume clearly cannot hold the movie.
    static func checkSpace(at folder: URL, needs bytes: Int64, available: Int64? = nil) throws {
        guard !skipsSpaceCheck || available != nil else { return }
        guard let free = available ?? Self.available(at: folder), free < bytes else { return }
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        throw EditorError("This movie needs about \(formatter.string(fromByteCount: bytes)), but “\(volumeName(for: folder))” has \(formatter.string(fromByteCount: free)) free. Free up space or choose another location.")
    }
}
