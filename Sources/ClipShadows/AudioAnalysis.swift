import CoreImage
import AVFoundation
import Foundation
import ImageIO
import StudioKit

struct AudioSpan: Equatable, Sendable {
    var start: Double
    var end: Double
    var duration: Double { end - start }
}

/// A relink can reuse the old path, length and modification date. SaveVersion
/// also checks the file identity and change time without reading the media.
struct AudioSource: Hashable, Sendable {
    let url: URL
    let duration: Double
    let version: SaveVersion

    init(_ url: URL, duration: Double) throws {
        guard duration.isFinite, duration > 0 else { throw EditorError("Choose a clip with an audio track.") }
        guard url.isFileURL, !url.path(percentEncoded: false).utf8.contains(0),
              let version = try? SaveVersion(at: url.resolvingSymlinksInPath()) else {
            throw EditorError("The preview source is unavailable. Relink it in the media library.")
        }
        self.url = url
        self.duration = duration
        self.version = version
    }

    // Versions at the same path can share a hash. Equality compares all three fields.
    func hash(into hasher: inout Hasher) {
        hasher.combine(url)
        hasher.combine(duration)
    }

    func checkCurrent() throws {
        guard try Self(url, duration: duration) == self else {
            throw EditorError("The audio changed while the preview was loading. Try again.")
        }
    }
}

struct SilenceReview: Identifiable {
    let id = UUID()
    let projectID: UUID
    let source: AudioSource
    let clip: TimelineClip
    let ranges: [AudioSpan]
    var removed: Double { max(0, (clip.sourceDuration - ranges.reduce(0) { $0 + $1.duration }) / clip.speed) }
}

struct AudioAnalysis {
    let peaks: [Float]
    let ranges: [AudioSpan]

    #if DEBUG
    @TaskLocal static var didLoadTracks: (@Sendable () -> Void)?
    #endif

    private static func audioTrack(_ asset: AVURLAsset) async throws -> AVAssetTrack? {
        let result: Result<AVAssetTrack?, Error>
        do { result = .success(try await asset.loadTracks(withMediaType: .audio).first) }
        catch { result = .failure(error) }
        #if DEBUG
        didLoadTracks?()
        #endif
        // A platform error can arrive after the consumer has cancelled the load.
        try Task.checkCancellation()
        return try result.get()
    }

    /// Decode in small buffers and retain at most 4,096 peaks, plus the active spans.
    /// The pause threshold is applied before padding so the displayed value is exact.
    /// Cancelling, or two minutes without a buffer (`stallLimit`), stops the reader.
    static func scan(_ url: URL, start: Double, end: Double, threshold: Double = -36,
                     minimumPause: Double = 0.55, pad: Double = 0.08, waveformOnly: Bool = false,
                     stallLimit: Duration = .seconds(120)) async throws -> Self {
        try Task.checkCancellation()
        let asset = AVURLAsset(url: url)
        guard end > start, let track = try await audioTrack(asset) else {
            throw EditorError("Choose a clip with an audio track.")
        }
        let reader = try AVAssetReader(asset: asset)
        reader.timeRange = CMTimeRange(start: CompositionBuilder.time(start), end: CompositionBuilder.time(end))
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
            AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 16_000, AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 32, AVLinearPCMIsFloatKey: true, AVLinearPCMIsNonInterleaved: false
        ])
        guard reader.canAdd(output) else { throw EditorError("Shadow Studio can’t read this audio format. Convert the file to WAV or M4A, then relink it.") }
        reader.add(output)
        let reads = SampleReads("audio")
        guard await reads.start(reader) else {
            try Task.checkCancellation()
            throw reader.error ?? EditorError("The audio in this clip can’t be read. Check that the file plays in QuickTime Player, or relink it.")
        }

        let sampleRate = 16_000.0
        let window = 320 // 20 ms
        let powerThreshold = Float(pow(10, threshold / 10))
        let bins = max(1, min(4096, Int(ceil((end - start) * 50))))
        var peaks = [Float](repeating: 0, count: bins)
        var ranges: [AudioSpan] = []
        var processed = 0
        var count = 0
        var power: Float = 0
        var peak: Float = 0

        func finishWindow() {
            guard count > 0 else { return }
            let t = Double(processed - count) / sampleRate
            let bin = min(bins - 1, max(0, Int(t / (end - start) * Double(bins))))
            peaks[bin] = max(peak, peaks[bin])
            if !waveformOnly && power / Float(count) >= powerThreshold {
                let span = AudioSpan(start: start + t, end: min(end, start + Double(processed) / sampleRate))
                if let last = ranges.last, span.start - last.end < minimumPause - 0.000001 {
                    ranges[ranges.count - 1].end = span.end
                } else {
                    ranges.append(span)
                }
            }
            power = 0
            peak = 0
            count = 0
        }
        // Reads run on their own queue (see SampleReads). Cancel and the watchdog release a blocked read.
        let watch = ReaderWatch(reader: reader, limit: stallLimit, reads: reads)
        defer { watch.release() }
        try await withTaskCancellationHandler {
            while let sample = await reads.next(output) {
                try Task.checkCancellation()
                watch.progressed()
                guard let block = sample.dataBuffer else { continue }
                let size = CMBlockBufferGetDataLength(block)
                var values = [Float](repeating: 0, count: size / MemoryLayout<Float>.size)
                guard size > 0, size % MemoryLayout<Float>.size == 0 else { continue }
                let status = values.withUnsafeMutableBytes {
                    CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: size, destination: $0.baseAddress!)
                }
                guard status == kCMBlockBufferNoErr else { throw EditorError("Part of the audio in this clip can’t be read. Relink an undamaged copy of the file.") }
                for value in values {
                    peak = max(peak, abs(value))
                    power += value * value
                    count += 1
                    processed += 1
                    if count == window { finishWindow() }
                }
            }
        } onCancel: {
            watch.release()
        }
        try Task.checkCancellation()
        if watch.happened { throw EditorError("Reading this audio stopped responding. Check that its drive is connected, then try again.") }
        finishWindow()
        guard reader.status == .completed else { throw reader.error ?? EditorError("Reading this audio was interrupted. Try again.") }
        if ranges.isEmpty { return Self(peaks: peaks, ranges: [.init(start: start, end: end)]) }
        var padded: [AudioSpan] = []
        for var span in ranges {
            span.start = span.start - start < minimumPause ? start : max(start, span.start - pad)
            span.end = end - span.end < minimumPause ? end : min(end, span.end + pad)
            if let last = padded.last, last.end >= span.start {
                padded[padded.count - 1].end = max(last.end, span.end)
            } else if span.end > span.start {
                padded.append(span)
            }
        }
        return Self(peaks: peaks, ranges: padded)
    }
}

actor MediaPreviews {
    static let shared = MediaPreviews()
    static let maxConcurrentScans = 4
    private typealias ScanReply = CheckedContinuation<Result<[Float], Error>, Never>
    private struct InFlightScan {
        let id: UUID
        let task: Task<Void, Never>
        var waiters: [UUID: ScanReply]
    }
    private let images = NSCache<NSString, CGImage>()
    private var waveforms: [AudioSource: [Float]] = [:]
    private var waveformOrder: [AudioSource] = []
    private var scans: [AudioSource: InFlightScan] = [:]
    // A cancelled scan can have no listeners while AVFoundation is still returning.
    // Keep those workers in the capacity limit, separately from visible requests.
    private var reservedScans = 0
    private var activeScans = 0
    private var scanWaiters: [(id: UUID, continuation: CheckedContinuation<Void, Error>)] = []
    private(set) var peakConcurrentScans = 0
    private let decodeWaveform: @Sendable (URL, Double) async throws -> [Float]

    init(decodeWaveform: @escaping @Sendable (URL, Double) async throws -> [Float] = { url, duration in
        try await AudioAnalysis.scan(url, start: 0, end: duration, waveformOnly: true).peaks
    }) {
        self.decodeWaveform = decodeWaveform
        images.totalCostLimit = 32 * 1024 * 1024
    }

    /// Observe registration and draining without relying on the speed of the audio decoder.
    func waveformActivity(for url: URL) -> (waiters: Int, running: Int, queued: Int) {
        let count = scans.reduce(0) { $0 + ($1.key.url == url ? $1.value.waiters.count : 0) }
        return (count, activeScans, scanWaiters.count)
    }

    /// Resolving symlinks touches the file system. Do that here, off the UI
    /// thread, and before a cached preview can be returned for a replaced file.
    private func source(_ asset: MediaAsset, in directory: URL) throws -> URL {
        try Task.checkCancellation()
        guard let url = ProjectLocation.mediaURL(asset.relativePath, in: directory),
              FileManager.default.isReadableFile(atPath: url.path) else {
            throw EditorError("The preview source is unavailable. Relink it in the media library.")
        }
        return url
    }

    func thumbnail(for media: MediaAsset, in directory: URL, at time: Double,
                   look: ColorLookPreset?) async throws -> CGImage {
        try await thumbnail(for: media, url: source(media, in: directory), at: time, look: look)
    }

    func waveform(for media: MediaAsset, in directory: URL) async throws -> [Float] {
        try await waveform(for: media, url: source(media, in: directory))
    }

    private func acquireScanSlot() async throws {
        try Task.checkCancellation()
        if reservedScans < Self.maxConcurrentScans {
            reservedScans += 1
            peakConcurrentScans = max(peakConcurrentScans, reservedScans)
            return
        }
        let waiterID = UUID()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                if Task.isCancelled {
                    continuation.resume(throwing: CancellationError())
                    return
                }
                scanWaiters.append((waiterID, continuation))
            }
        } onCancel: {
            Task { await self.cancelScanWaiter(waiterID) }
        }
    }

    private func cancelScanWaiter(_ id: UUID) {
        guard let index = scanWaiters.firstIndex(where: { $0.id == id }) else { return }
        let waiter = scanWaiters.remove(at: index)
        waiter.continuation.resume(throwing: CancellationError())
    }

    private func releaseScanSlot() {
        if !scanWaiters.isEmpty {
            let next = scanWaiters.removeFirst()
            next.continuation.resume()
        } else {
            reservedScans -= 1
        }
    }

    private func finishScan(source: AudioSource, id: UUID, result: Result<[Float], Error>) {
        // The last listener may have cancelled and a new read started for the same URL.
        guard let scan = scans[source], scan.id == id else { return }
        scans[source] = nil
        if case let .success(peaks) = result {
            if waveforms[source] == nil {
                waveformOrder.append(source)
                while waveformOrder.count > 128 {
                    let evicted = waveformOrder.removeFirst()
                    waveforms.removeValue(forKey: evicted)
                }
            }
            waveforms[source] = peaks
        }
        for reply in scan.waiters.values { reply.resume(returning: result) }
    }

    private func cancelWaveform(source: AudioSource, waiter: UUID) {
        guard let reply = scans[source]?.waiters.removeValue(forKey: waiter) else { return }
        if scans[source]?.waiters.isEmpty == true {
            scans.removeValue(forKey: source)?.task.cancel()
        }
        reply.resume(returning: .failure(CancellationError()))
    }

    private func scanWaveform(source: AudioSource, id: UUID) async {
        do {
            try await acquireScanSlot()
            activeScans += 1
            defer { activeScans -= 1 }
            let reservation = SampleReads.Reservation { [weak self] in
                Task { await self?.releaseScanSlot() }
            }
            try Task.checkCancellation()
            try source.checkCurrent()
            let peaks = try await SampleReads.$reservation.withValue(reservation) {
                try await decodeWaveform(source.url, source.duration)
            }
            try source.checkCurrent()
            finishScan(source: source, id: id, result: .success(peaks))
        } catch {
            finishScan(source: source, id: id, result: .failure(error))
        }
    }

    func thumbnail(for media: MediaAsset, url: URL, at time: Double = 0, look: ColorLookPreset?) async throws -> CGImage {
        guard let look, look != .neutral else { return try await thumbnail(for: media, url: url, at: time) }
        let key = "\(url.absoluteString)-\(Int(time * 10))-\(look.rawValue)" as NSString
        if let cached = images.object(forKey: key) { return cached }
        let plain = try await thumbnail(for: media, url: url, at: time)
        let source = CIImage(cgImage: plain)
        let graded = ColorPipeline.applyGrade(to: source, grade: look.grade, canvasSize: source.extent.size)
        guard let image = ColorPipeline.sharedCIContext.createCGImage(graded, from: source.extent) else {
            throw EditorError("This look can’t be previewed. Relink the clip in the media library.")
        }
        images.setObject(image, forKey: key, cost: image.bytesPerRow * image.height)
        return image
    }

    func thumbnail(for media: MediaAsset, url: URL, at time: Double = 0) async throws -> CGImage {
        let key = "\(url.absoluteString)-\(Int(time * 10))" as NSString
        if let cached = images.object(forKey: key) { return cached }
        let image: CGImage
        if media.kind == .image {
            guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                  let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceThumbnailMaxPixelSize: 320
                  ] as CFDictionary) else { throw EditorError("This image can’t be previewed. Relink it in the media library.") }
            image = cg
        } else {
            let generator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
            generator.appliesPreferredTrackTransform = true
            generator.maximumSize = CGSize(width: 320, height: 320)
            generator.requestedTimeToleranceBefore = .zero
            generator.requestedTimeToleranceAfter = CMTime(seconds: 0.15, preferredTimescale: 600)
            image = try await generator.image(at: CompositionBuilder.time(time)).image
        }
        images.setObject(image, forKey: key, cost: image.bytesPerRow * image.height)
        return image
    }

    func waveform(for media: MediaAsset, url: URL) async throws -> [Float] {
        try Task.checkCancellation()
        let source = try AudioSource(url, duration: media.duration)
        try Task.checkCancellation()
        if let peaks = waveforms[source] { return peaks }
        // Waiting directly on a shared task traps a cancelled listener behind its peers.
        // This actor gives each listener its own single-use reply instead.
        let waiter = UUID()
        let result = await withTaskCancellationHandler {
            await withCheckedContinuation { (reply: ScanReply) in
                if Task.isCancelled {
                    reply.resume(returning: .failure(CancellationError()))
                } else if scans[source] != nil {
                    scans[source]?.waiters[waiter] = reply
                } else {
                    let id = UUID()
                    let task = Task(priority: .utility) {
                        await self.scanWaveform(source: source, id: id)
                    }
                    scans[source] = InFlightScan(id: id, task: task, waiters: [waiter: reply])
                }
            }
        } onCancel: {
            Task { await self.cancelWaveform(source: source, waiter: waiter) }
        }
        try Task.checkCancellation()
        return try result.get()
    }
}
