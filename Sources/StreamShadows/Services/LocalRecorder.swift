import Foundation
import StudioKit
import Darwin

public enum LocalRecorderError: LocalizedError, Sendable {
    case alreadyRecording
    case ffmpegNotFound
    case directoryCreationFailed(String)
    case insufficientDiskSpace(String)
    case processFailedToStart(String)

    public var errorDescription: String? {
        switch self {
        case .alreadyRecording:
            return "A recording is already active or finishing."
        case .ffmpegNotFound:
            return "FFmpeg was not found. Install FFmpeg (e.g. `brew install ffmpeg`) or set its path in the Output tab."
        case .directoryCreationFailed(let msg):
            return "Could not create recordings folder: \(msg)"
        case .insufficientDiskSpace(let msg):
            return msg
        case .processFailedToStart(let msg):
            return "Failed to launch FFmpeg recorder: \(msg)"
        }
    }
}

/// Remembers what the operator approved before a recording countdown begins.
struct RecordingDestination: Sendable {
    let url: URL
    private enum Policy: Sendable {
        case automatic
        case selected(SaveVersion?)
    }
    private let policy: Policy
    private let folder: SaveDirectory?

    private init(url: URL, policy: Policy) {
        self.url = url
        self.policy = policy
        folder = try? SaveDirectory(containing: url)
    }

    func checkedFolder() throws -> SaveDirectory {
        let current = try SaveDirectory(containing: url)
        guard folder == nil || folder == current else { throw SaveDirectory.Changed() }
        return current
    }

    static func automatic(in directory: URL, format: RecordingFormat, date: Date = Date()) -> Self {
        Self(url: LocalRecorder.makeRecordingURL(in: directory, format: format, date: date), policy: .automatic)
    }

    static func replay(in directory: URL, date: Date = Date()) -> Self {
        Self(url: LocalRecorder.namedURL(RecordingItem.replayPrefix, in: directory, format: .mp4, date: date), policy: .automatic)
    }

    static func selected(_ url: URL, format: RecordingFormat) throws -> Self {
        let normalized = LocalRecorder.normalizedOutputURL(url, format: format)
        return try Self(url: normalized, policy: .selected(SaveVersion(at: normalized)))
    }

    func finalize(staging: URL, swap: ((URL, URL) -> Int32)? = nil) throws -> URL {
        let manager = FileManager.default
        let directory = try checkedFolder()
        guard staging.standardizedFileURL != url.standardizedFileURL,
              let take = try SaveVersion(at: staging), take.size > 0 else {
            throw CocoaError(.fileReadCorruptFile)
        }
        switch policy {
        case .selected(let original):
            if let original, let current = try SaveVersion(at: url) {
                guard current == original else { throw CocoaError(.fileWriteFileExists) }
                let created = try manager.attributesOfItem(atPath: staging.path)[.creationDate]
                try FilePublication.inheritMetadata(from: url, to: staging)
                do {
                    try directory.replace(staging, withVersion: take, at: url, expecting: original, swap: swap)
                } catch let error as POSIXError where error.code == .ENOTSUP || error.code == .EINVAL {
                    // The volume cannot verify which file it displaced. Keep the
                    // approved name intact and return the actual new take URL.
                    // That separate take keeps the approved file's permissions and tags, not its age.
                    if let created { try manager.setAttributes([.creationDate: created], ofItemAtPath: staging.path) }
                    return try saveAlongside(staging, in: directory)
                } catch let error as POSIXError where error.code == .ENOENT {
                    // The approved name vanished. An exclusive publication
                    // still refuses a different file that arrives meanwhile.
                    guard try SaveVersion(at: staging)?.isSameFile(as: take) == true else { throw error }
                    try directory.publish(staging, to: url)
                }
            } else {
                try directory.publish(staging, to: url)
            }
            return url
        case .automatic:
            return try saveAlongside(staging, in: directory)
        }
    }

    private func saveAlongside(_ staging: URL, in directory: SaveDirectory) throws -> URL {
        let name = url.deletingPathExtension().lastPathComponent
        let folder = url.deletingLastPathComponent()
        var candidate = url
        var number = 1
        while true {
            do {
                try directory.publish(staging, to: candidate)
                return candidate
            } catch let error as CocoaError where error.code == .fileWriteFileExists {
                number += 1
                candidate = folder.appendingPathComponent("\(name)-\(number)").appendingPathExtension(url.pathExtension)
            }
        }
    }

    typealias SaveConflict = SaveDirectory.Conflict
}

/// Records the composited video and mixed stereo audio directly to local MP4, MKV, or MOV files.
/// Features timestamped capture, pause/resume, disk-space checks, and graceful EOF finalization.
public final class LocalRecorder: @unchecked Sendable {
    /// The hardware encoder may stop reading both tracks after the first
    /// picture while it creates its session. Only the first second of a take
    /// gets extra room. Keep the same byte ceiling and three BGRA inputs.
    public static let maxPendingVideoFrames = 60
    public static let maxPendingAudioFrames = 50
    static let maxUnconvertedFrames = 3
    static let maxPackedBytes = 80 * 1024 * 1024
    static func videoLimit(for preset: VideoQualityPreset, starting: Bool = false) -> Int {
        let packed = preset.width * preset.height * 3 / 2
        let count = starting ? preset.fps : preset.fps * 3 / 10
        return min(maxPendingVideoFrames, count, maxPackedBytes / packed)
    }

    public static let minimumFreeDiskBytes: Int64 = 150 * 1024 * 1024 // 150 MB

    private let lock = NSLock()
    private let lifecycle = NSLock()
    private let finalization = DispatchGroup()
    private var process: Process?
    private var input: RecordingInput?
    private var stagingURL: URL?
    public var inProgressURL: URL? { lock.withLock { stagingURL } }

    private var origin: UInt64 = 0
    private var activeSegmentStartNs: UInt64 = 0
    private var pauseTime: UInt64 = 0
    private var isStopping = true
    private var isPaused = false
    private var separateAudio = false
    private var lastErrorLine: String?

    private var pendingVideoFrames: Int = 0
    private var unconvertedFrames = 0
    private var pendingAudioFrames: Int = 0
    private var droppedFrames = 0
    private var droppedAudio = 0
    // What reached the encoder, so a take stopped before its first picture is not kept as interrupted.
    private var acceptedVideo = false
    private var acceptedAudioBytes = 0

    /// Reported when a take ends before anything worth keeping was written.
    public static let nothingRecordedMessage = "Recording stopped before any media was written."
    /// A stopped take with no picture and less sound than this holds nothing to recover.
    static let discardableAudioBytes = 2 * Int(AudioMixer.sampleRate) * AudioMixer.channels * MemoryLayout<Int16>.size
    public var droppedVideoFrames: Int { lock.withLock { droppedFrames } }
    var droppedAudioBlocks: Int { lock.withLock { droppedAudio } }

    // Both tracks go through both queues in capture order. A blocked pipe must
    // not keep the larger shared compositor buffers or delay their conversion.
    private let prepare = DispatchQueue(label: "com.shadowfetch.streamshadows.recorder.convert", qos: .userInitiated)
    private let writer = DispatchQueue(label: "com.shadowfetch.streamshadows.recorder.input", qos: .userInitiated)

    public var onLogLine: (@Sendable (String) -> Void)?
    public var onFinished: (@Sendable (URL?, Int32, String?) -> Void)?

    private let uptimeNanoseconds: @Sendable () -> UInt64

    public convenience init() {
        self.init(uptimeNanoseconds: { DispatchTime.now().uptimeNanoseconds })
    }

    init(uptimeNanoseconds: @escaping @Sendable () -> UInt64) {
        self.uptimeNanoseconds = uptimeNanoseconds
        signal(SIGPIPE, SIG_IGN)
    }

    public static func defaultRecordingsDirectory(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        home: URL = FileManager.default.homeDirectoryForCurrentUser,
        app: String? = Bundle.main.bundleIdentifier
    ) -> URL {
        if let custom = environment["STREAMSHADOWS_RECORDINGS"], !custom.isEmpty {
            return URL(fileURLWithPath: custom, isDirectory: true).standardizedFileURL
        }
        return home.appendingPathComponent("Movies", isDirectory: true)
            .appendingPathComponent(StudioCopy.folder(app) + "/Recordings", isDirectory: true)
    }

    private static let filenameDateLock = NSLock()
    static let filenameDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        // Names must sort and match on every Mac, whatever its region, calendar or digits.
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss-SSS"
        return formatter
    }()

    public static func makeRecordingURL(in directory: URL, format: RecordingFormat, date: Date = Date()) -> URL {
        namedURL("Shadow Studio ", in: directory, format: format, date: date)
    }

    static func namedURL(_ prefix: String, in directory: URL, format: RecordingFormat, date: Date) -> URL {
        let stamp = filenameDateLock.withLock { filenameDateFormatter.string(from: date) }
        return directory.appendingPathComponent("\(prefix)\(stamp).\(format.fileExtension)")
    }

    static func normalizedOutputURL(_ url: URL, format: RecordingFormat) -> URL {
        let ext = url.pathExtension.lowercased()
        if ext.isEmpty {
            return url.appendingPathExtension(format.fileExtension)
        }
        return url
    }

    public static func availableDiskSpaceBytes(for directory: URL) -> Int64? {
        let values = try? directory.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        // Some volumes cannot report purgeable capacity. Check actual free space.
        var info = statvfs()
        guard statvfs(directory.path, &info) == 0 else { return values?.volumeAvailableCapacityForImportantUsage }
        let physical = Int64(info.f_bavail) * Int64(info.f_frsize)
        let reported = values?.volumeAvailableCapacityForImportantUsage ?? 0
        return reported > 0 ? min(physical, reported) : physical
    }

    /// URL resource values cache metadata across copies of the same URL. Ask the
    /// filesystem for the current length each time a growing take is inspected.
    static func recordingFileSize(at url: URL) throws -> Int64 {
        var info = stat()
        guard lstat(url.path, &info) == 0 else {
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }
        guard info.st_mode & S_IFMT == S_IFREG else { throw POSIXError(.EINVAL) }
        return info.st_size
    }

    public static func formatByteCount(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: max(0, bytes))
    }

    public static func buildFFmpegArguments(
        preset: VideoQualityPreset,
        encoder: VideoEncoderPreference,
        format: RecordingFormat,
        outputPath: String,
        highQuality: Bool = false, separateAudio: Bool = false
    ) -> [String] {
        let recordBitrateKbps = preset.recordingVideoBitrateKbps(highQuality: highQuality)

        // The muxer closes a fragment on the next keyframe. Bound the
        // uncommitted interval without changing the live publisher or MKV.
        let fragmented = format == .mp4 || format == .mov
        var args: [String] = [
            "-hide_banner",
            "-loglevel", "warning",
            "-n", "-abort_on", "empty_output+empty_output_stream",
        ]
        args += [
            // Tag the input. The pixels are already limited-range BT.709 and
            // asking for an output conversion can silently alter their colors.
            "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-color_range", "tv",
            "-f", "matroska", "-nofind_stream_info", "-i", "pipe:0",
            "-map", "0:v:0", "-map", separateAudio ? "0:a" : "0:a:0",
            "-af", "aresample=async=1:min_hard_comp=0.05:first_pts=0",
            "-fps_mode", "cfr",
            // Video encoding
            "-c:v", encoder.rawValue,
            "-pix_fmt", "nv12",
            "-r", "\(preset.fps)",
            "-g", String(preset.fps * (fragmented ? 1 : 2))
        ]

        if encoder == .hardwareVideoToolbox {
            args.append(contentsOf: [
                "-profile:v", "high",
                "-coder", "cabac",
                "-prio_speed", "true",
                "-b:v", "\(recordBitrateKbps)k",
                "-realtime", "true",
                "-bf", "0"
            ])
        } else {
            args.append(contentsOf: ["-preset", "veryfast", "-tune", "zerolatency", "-crf", highQuality ? "16" : "20"])
        }

        // Audio encoding
        args.append(contentsOf: [
            "-c:a", "aac",
            "-b:a", highQuality ? "320k" : "192k",
            "-ar", "48000",
            "-ac", "2"
        ])

        if separateAudio {
            for (index, title) in ["Mix", "Desktop", "Microphone"].enumerated() {
                args += ["-metadata:s:a:\(index)", "title=\(title)", "-metadata:s:a:\(index)", "handler_name=\(title)",
                         "-disposition:a:\(index)", index == 0 ? "default" : "0"]
            }
        }

        if fragmented {
            args.append(contentsOf: ["-movflags", "+frag_keyframe+empty_moov+default_base_moof", "-flush_packets", "1"])
        }

        args.append(outputPath.hasPrefix("-") ? "./\(outputPath)" : outputPath)
        return args
    }

    public func setPaused(_ paused: Bool) {
        lock.withLock {
            guard isPaused != paused, !isStopping else { return }
            let now = uptimeNanoseconds()
            if paused {
                pauseTime = now
            } else {
                origin += now - pauseTime
                activeSegmentStartNs = now
            }
            self.isPaused = paused
        }
    }

    @discardableResult
    public func start(
        outputURL: URL,
        format: RecordingFormat,
        preset: VideoQualityPreset,
        encoder: VideoEncoderPreference,
        customFFmpegPath: String = "",
        highQuality: Bool = false, separateAudio: Bool = false
    ) throws -> URL {
        try start(destination: RecordingDestination.selected(outputURL, format: format),
                  format: format, preset: preset, encoder: encoder, customFFmpegPath: customFFmpegPath,
                  highQuality: highQuality, separateAudio: separateAudio)
    }

    @discardableResult
    func start(destination: RecordingDestination, format: RecordingFormat, preset: VideoQualityPreset,
               encoder: VideoEncoderPreference, customFFmpegPath: String = "", highQuality: Bool = false, separateAudio: Bool = false) throws -> URL {
        try lifecycle.withLock {
            guard lock.withLock({ process == nil }) else { throw LocalRecorderError.alreadyRecording }
            try launch(destination: destination, format: format, preset: preset, encoder: encoder,
                       customFFmpegPath: customFFmpegPath, highQuality: highQuality, separateAudio: separateAudio)
        }
        onLogLine?("Recording started → \(destination.url.path)")
        return destination.url
    }

    private func launch(destination: RecordingDestination, format: RecordingFormat, preset: VideoQualityPreset,
                        encoder: VideoEncoderPreference, customFFmpegPath: String, highQuality: Bool, separateAudio: Bool) throws {
        guard let ffmpegPath = RTMPStreamer.detectFFmpegPath(customPath: customFFmpegPath) else {
            throw LocalRecorderError.ffmpegNotFound
        }

        let parentDir = destination.url.deletingLastPathComponent()
        do {
            try FileManager.default.createDirectory(at: parentDir, withIntermediateDirectories: true)
        } catch {
            throw LocalRecorderError.directoryCreationFailed(error.localizedDescription)
        }

        if let freeBytes = Self.availableDiskSpaceBytes(for: parentDir), freeBytes < Self.minimumFreeDiskBytes {
            throw LocalRecorderError.insufficientDiskSpace(
                "Not enough disk space to record (\(Self.formatByteCount(freeBytes)) available). Free up space or choose another drive."
            )
        }

        // Finalize alongside the destination so approving Replace in the save panel
        // cannot truncate the previous take if capture fails or is stopped early.
        let staging = parentDir.appendingPathComponent(".streamshadows-\(UUID()).\(format.fileExtension)")
        let folder = try destination.checkedFolder()
        let args = Self.buildFFmpegArguments(
            preset: preset,
            encoder: encoder,
            format: format,
            outputPath: staging.path,
            highQuality: highQuality, separateAudio: separateAudio
        )

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: ffmpegPath)
        proc.arguments = args
        proc.environment = RTMPStreamer.encoderEnvironment(ProcessInfo.processInfo.environment)

        let input = Pipe()
        guard let recording = RecordingInput(handle: input.fileHandleForWriting, preset: preset, encoder: encoder) else {
            throw LocalRecorderError.processFailedToStart("Could not prepare the recording color converter.")
        }
        proc.standardInput = input
        let stderrPipe = Pipe()
        proc.standardError = stderrPipe
        proc.standardOutput = FileHandle.nullDevice

        lock.withLock {
            self.process = proc
            self.origin = uptimeNanoseconds()
            self.activeSegmentStartNs = self.origin
            self.stagingURL = staging
            self.isStopping = false
            self.isPaused = false
            self.separateAudio = separateAudio
            self.lastErrorLine = nil
            self.pendingVideoFrames = 0
            self.unconvertedFrames = 0
            self.pendingAudioFrames = 0
            self.droppedFrames = 0
            self.droppedAudio = 0
            self.acceptedVideo = false
            self.acceptedAudioBytes = 0
        }

        let diagnostics = EncoderDiagnostics(handle: stderrPipe.fileHandleForReading) { [weak self] line in
            guard let self else { return }
            self.lock.withLock { EncoderDiagnostics.retainCause(line, in: &self.lastErrorLine) }
            self.onLogLine?("[REC] \(line)")
        }

        let completion = finalization
        completion.enter()
        proc.terminationHandler = { [weak self] terminatedProc in
            defer { completion.leave() }
            diagnostics.finish()
            guard let self else { return }
            let code = terminatedProc.terminationStatus
            let (detail, discardable) = self.lock.withLock {
                // Stop was requested before the encoder exited, and it never received a picture or two seconds of sound.
                let empty = self.isStopping && !self.acceptedVideo && self.acceptedAudioBytes < Self.discardableAudioBytes
                self.isStopping = true
                return (self.lastErrorLine, empty)
            }
            let (finalURL, error) = Self.finishFile(staging: staging, destination: destination, exitCode: code,
                                                    encoderDetail: detail, discardable: discardable, folder: folder)
            self.cleanupInput()
            self.onFinished?(finalURL, code, error)
        }

        do {
            try proc.run()
        } catch {
            try? input.fileHandleForReading.close()
            try? stderrPipe.fileHandleForWriting.close()
            diagnostics.finish()
            completion.leave()
            cleanupInput()
            throw LocalRecorderError.processFailedToStart(error.localizedDescription)
        }
        // Close parent's unused ends of the pipes so EOF propagates reliably.
        try? input.fileHandleForReading.close()
        try? stderrPipe.fileHandleForWriting.close()

        let handle = input.fileHandleForWriting
        lock.withLock {
            guard self.process === proc, !isStopping else { return }
            self.input = recording
            writer.async {
                let header = TimestampedCapture.nv12Header(width: preset.width, height: preset.height,
                                                           fps: preset.fps, separateAudio: separateAudio)
                TimestampedCapture.write(header, to: handle.fileDescriptor)
            }
        }
    }

    static func finishFile(staging: URL, destination: RecordingDestination, exitCode: Int32,
                           encoderDetail: String?, discardable: Bool = false, folder: SaveDirectory? = nil) -> (URL?, String?) {
        guard let original = try? destination.checkedFolder(), folder == nil || folder == original else {
            return (nil, SaveDirectory.Changed().localizedDescription)
        }
        let size: Int64
        do {
            size = try recordingFileSize(at: staging)
        } catch let error as POSIXError where error.code == .ENOENT {
            return (nil, encoderDetail.map { "Recording failed: \($0)" } ?? "No recording file was found at \(staging.path).")
        } catch {
            return (nil, "Could not inspect the recording. Check for the take at \(staging.path): \(error.localizedDescription)")
        }
        guard size > 0 else {
            // Only remove a confirmed empty regular file. unlink cannot remove a directory.
            original.discard(staging)
            return (nil, encoderDetail.map { "Recording failed: \($0)" } ?? nothingRecordedMessage)
        }
        guard exitCode == 0 else {
            // FFmpeg aborts a take whose video stream stayed empty, after writing only headers and a little audio.
            // Keeping that file would list an unrecoverable take as Interrupted.
            if discardable {
                original.discard(staging)
                return (nil, nothingRecordedMessage)
            }
            return (nil, "Recording interrupted. Partial file at \(staging.path). \(encoderDetail ?? "")")
        }
        do {
            return (try destination.finalize(staging: staging), nil)
        } catch let conflict as RecordingDestination.SaveConflict {
            return (nil, conflict.detail)
        } catch {
            return (nil, "Could not finalize recording. Recover the take at \(staging.path): \(error.localizedDescription)")
        }
    }

    /// Each take owns its converter. Only the serial prepare queue touches its
    /// mutable vImage state. The writer owns each output until its last byte is sent.
    private final class RecordingInput: @unchecked Sendable {
        let handle: FileHandle
        let frameBytes: Int
        let capacity: Int
        let openingCapacity: Int
        let hardware: Bool
        private let converter: NV12Converter
        private let pool = FrameBufferPool(maxPoolSize: 2)

        init?(handle: FileHandle, preset: VideoQualityPreset, encoder: VideoEncoderPreference) {
            guard let converter = NV12Converter(width: preset.width, height: preset.height) else { return nil }
            self.handle = handle
            self.converter = converter
            frameBytes = preset.width * preset.height * 4
            capacity = LocalRecorder.videoLimit(for: preset)
            openingCapacity = LocalRecorder.videoLimit(for: preset, starting: true)
            hardware = encoder == .hardwareVideoToolbox
        }

        func pack(_ frame: PooledFrameBuffer) -> PooledFrameBuffer? {
            defer { frame.recycle() }
            let result = pool.acquire(byteCount: converter.nv12ByteCount)
            guard converter.convertBGRA(frame.pointer, byteCount: frame.byteCount, into: result) != nil else {
                result.recycle()
                return nil
            }
            return result
        }
    }

    private enum Packet: Sendable {
        case video(PooledFrameBuffer)
        case audio([Data])
    }

    public func writeVideoFrame(_ buffer: PooledFrameBuffer) { enqueue(.video(buffer)) }
    public func writeAudioFrame(_ data: Data) { enqueue(.audio([data])) }

    func writeAudioFrame(_ data: Data, captureTimeNs: UInt64, stems: [Data] = []) {
        enqueue(.audio([data] + stems), captureTimeNs: captureTimeNs)
    }

    private func enqueue(_ incoming: Packet, captureTimeNs: UInt64? = nil) {
        lock.withLock {
            let now = uptimeNanoseconds()
            let capture = min(captureTimeNs ?? now, now)
            guard !isStopping, !isPaused, let input, let owner = process else {
                if case .video(let buffer) = incoming { buffer.recycle() }
                return
            }
            let milliseconds = (max(capture, activeSegmentStartNs) - origin) / 1_000_000
            // Use arrival time, even for delayed audio. Once startup ends,
            // drain any remaining surplus without discarding queued packets.
            let opening = input.hardware && now >= origin && now - origin < 1_000_000_000
            switch incoming {
            case .video(let buffer):
                guard buffer.byteCount == input.frameBytes, unconvertedFrames < Self.maxUnconvertedFrames,
                      pendingVideoFrames < (opening ? input.openingCapacity : input.capacity) else {
                    droppedFrames += 1
                    buffer.recycle()
                    return
                }
                pendingVideoFrames += 1
                unconvertedFrames += 1
                prepare.async {
                    let packed = input.pack(buffer)
                    self.lock.withLock {
                        guard self.process === owner else { return }
                        self.unconvertedFrames -= 1
                        if packed != nil {
                            self.acceptedVideo = true
                        } else {
                            self.pendingVideoFrames -= 1
                            self.droppedFrames += 1
                        }
                    }
                    if let packed {
                        self.write(.video(packed), at: milliseconds, to: input.handle, owner: owner)
                    }
                }
            case .audio(let tracks):
                let data = tracks[0]
                // A delayed chunk can straddle Start or Resume. Retain only its active stereo samples.
                let audio: Data
                if capture < activeSegmentStartNs {
                    let gap = activeSegmentStartNs - capture
                    let seconds = gap / 1_000_000_000
                    let remainder = gap % 1_000_000_000
                    let rate = UInt64(AudioMixer.sampleRate)
                    let skippedFrames = seconds * rate + (remainder * rate + 999_999_999) / 1_000_000_000
                    let stride = AudioMixer.channels * MemoryLayout<Int16>.size
                    guard skippedFrames < UInt64(data.count / stride) else { return }
                    audio = data.dropFirst(Int(skippedFrames) * stride)
                } else {
                    audio = data
                }
                guard pendingAudioFrames < (opening ? Self.maxPendingAudioFrames : 16) else {
                    droppedAudio += 1
                    return
                }
                pendingAudioFrames += 1
                acceptedAudioBytes += audio.count
                var channels = [audio]
                if separateAudio {
                    for index in 1...2 {
                        channels.append(tracks.indices.contains(index) && tracks[index].count == data.count
                                        ? tracks[index].suffix(audio.count) : Data(count: audio.count))
                    }
                }
                prepare.async { [channels] in
                    self.write(.audio(channels), at: milliseconds, to: input.handle, owner: owner)
                }
            }
        }
    }

    private func write(_ packet: Packet, at milliseconds: UInt64, to handle: FileHandle, owner: Process) {
        writer.async {
            let fd = handle.fileDescriptor
            switch packet {
            case .video(let buffer):
                TimestampedCapture.write(TimestampedCapture.packetPrefix(video: true, milliseconds: milliseconds,
                                                                        bytes: buffer.byteCount), to: fd)
                TimestampedCapture.write(fd: fd, base: buffer.pointer, count: buffer.byteCount)
                buffer.recycle()
            case .audio(let tracks):
                for (index, bytes) in tracks.enumerated() {
                    let prefix = TimestampedCapture.packetPrefix(video: false, milliseconds: milliseconds,
                                                                 bytes: bytes.count, audioIndex: UInt8(index))
                    TimestampedCapture.write(prefix, to: fd)
                    TimestampedCapture.write(bytes, to: fd)
                }
            }
            self.lock.withLock {
                guard self.process === owner else { return }
                switch packet {
                case .video: self.pendingVideoFrames -= 1
                case .audio: self.pendingAudioFrames -= 1
                }
            }
        }
    }

    private func closeInputLocked() {
        if let input {
            // EOF must follow even the last packet still waiting for conversion.
            prepare.async { self.writer.async { try? input.handle.close() } }
            self.input = nil
        }
    }

    public func stop() {
        _ = requestStop()
    }

    private func requestStop() -> Process? {
        let proc = lifecycle.withLock {
            lock.withLock {
                isStopping = true
                isPaused = false
                closeInputLocked()
                return process
            }
        }

        return proc
    }

    /// Ask the muxer to finish and wait at most `timeout` seconds. Returns false
    /// when the file is still being written, for example on a stalled network
    /// volume. The staging file then stays on disk for the Library to recover.
    func finish(timeout: TimeInterval) async -> Bool {
        _ = requestStop()
        return await withCheckedContinuation { done in
            let once = OneShot()
            finalization.notify(queue: .global(qos: .utility)) { if once.claim() { done.resume(returning: true) } }
            DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + max(0, timeout)) {
                if once.claim() { done.resume(returning: false) }
            }
        }
    }

    func forceStop() {
        if let proc = requestStop(), proc.isRunning { kill(proc.processIdentifier, SIGKILL) }
    }

    /// Keep the app alive until the child exits and recording finalization has finished.
    public func stopAndWait(timeout: TimeInterval = 3) {
        let proc = requestStop()
        if finalization.wait(timeout: .now() + timeout) == .timedOut, let proc, proc.isRunning {
            kill(proc.processIdentifier, SIGKILL)
            _ = finalization.wait(timeout: .now() + 1)
        }
    }

    private func cleanupInput() {
        lock.withLock {
            closeInputLocked()
            process = nil
            stagingURL = nil
        }
    }
}

/// Lets the first of several callbacks win, so a continuation resumes exactly once.
final class OneShot: @unchecked Sendable {
    private let lock = NSLock()
    private var claimed = false
    func claim() -> Bool {
        lock.withLock {
            if claimed { return false }
            claimed = true
            return true
        }
    }
}
