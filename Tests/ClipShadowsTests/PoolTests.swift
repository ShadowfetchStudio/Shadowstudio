import AVFoundation
import Foundation
import Synchronization
import Testing
@testable import ClipShadows

/// AVFoundation's readers need a free Swift cooperative thread to make progress. A hosted runner
/// has three, and in run 49882418172 three parallel tests each blocked one inside
/// `copyNextSampleBuffer`, which stopped every reader, the export stall check and every time
/// limit. These tests leave three cooperative threads free, run one more reader than that, and
/// pass only if the work finishes while the other threads are still parked. Before the fix each
/// one waited until the parked threads gave up.
@Suite(.hangGuard, .serialized)
struct PoolTests {
    static let free = 3

    @Test func audioScansFinishWithThreeFreeCooperativeThreads() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let sound = try (0...Self.free).map { fixture.root.appending(path: try fixture.tone("pool-\($0)", duration: 2).relativePath) }
        let pool = CooperativePool.occupy(leaving: Self.free)
        defer { pool.release() }
        let clock = ContinuousClock()
        let began = clock.now
        try await withThrowingTaskGroup(of: AudioAnalysis.self) { group in
            for url in sound { group.addTask { try await AudioAnalysis.scan(url, start: 0, end: 2) } }
            for try await analysis in group { #expect((analysis.peaks.max() ?? 0) > 0.4) }
        }
        let elapsed = began.duration(to: clock.now)
        let held = pool.release()
        print("Pool: \(sound.count) scans with \(pool.parked) cooperative threads parked: \(elapsed)")
        #expect(held, "The scans finished only after the parked threads gave up")
    }

    /// The timeline asks for one waveform per source on screen, each in its own task, so a project
    /// with as many sources as the Mac has cores filled the pool the same way.
    @Test func timelineWaveformsFinishWithThreeFreeCooperativeThreads() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let sounds = try (0...Self.free).map { try fixture.tone("pool-wave-\($0)", duration: 2) }
        let pool = CooperativePool.occupy(leaving: Self.free)
        defer { pool.release() }
        let clock = ContinuousClock()
        let began = clock.now
        try await withThrowingTaskGroup(of: [Float].self) { group in
            for sound in sounds {
                let url = fixture.root.appending(path: sound.relativePath)
                group.addTask { try await MediaPreviews.shared.waveform(for: sound, url: url) }
            }
            for try await peaks in group { #expect((peaks.max() ?? 0) > 0.4) }
        }
        let elapsed = began.duration(to: clock.now)
        let held = pool.release()
        print("Pool: \(sounds.count) timeline waveforms with \(pool.parked) cooperative threads parked: \(elapsed)")
        #expect(held, "The waveforms finished only after the parked threads gave up")
    }

    @Test func stalledExportEndsWithThreeFreeCooperativeThreads() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let cue = CaptionCue(id: UUID(), text: "HOLD", startTime: 0, endTime: 1, style: .cleanBox, yPosition: 0.5)
        var project = ClipProject()
        project.captions = [cue]
        let source = project
        let tone = try fixture.tone("pool-sound", duration: 2)
        let sound = fixture.root.appending(path: tone.relativePath)
        VideoCompositor.heldCaptions.withLock { _ = $0.insert(cue.id) }
        defer { VideoCompositor.heldCaptions.withLock { _ = $0.remove(cue.id) } }
        let url = fixture.root.appending(path: "held.mp4")
        let pool = CooperativePool.occupy(leaving: Self.free)
        defer { pool.release() }
        let clock = ContinuousClock()
        let began = clock.now
        // The held export never gets a frame. The scans take the remaining free threads.
        try await withThrowingTaskGroup(of: Void.self) { group in
            group.addTask {
                await #expect(throws: EditorError.self) {
                    try await HardwareExporter.export(project: source, resolveURL: { _ in nil }, codec: .h264, canvas: .square1x1,
                                                      fps: .fps24, destinationURL: url, stallLimit: .seconds(2)) { _, _ in }
                }
            }
            for _ in 0..<Self.free { group.addTask { _ = try await AudioAnalysis.scan(sound, start: 0, end: 2) } }
            try await group.waitForAll()
        }
        let elapsed = began.duration(to: clock.now)
        let held = pool.release()
        print("Pool: two-second stall check beside \(Self.free) scans with \(pool.parked) cooperative threads parked: \(elapsed)")
        #expect(held, "The stall check ran only after the parked threads gave up")
        #expect(try FileManager.default.contentsOfDirectory(atPath: fixture.root.path) == [tone.relativePath])
    }

    @Test func exportAndScansShareThreeFreeCooperativeThreads() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let video = try await fixture.video("pool", color: .blue, frames: 12)
        let tone = try fixture.tone("pool-sound", duration: 2)
        var project = ClipProject()
        project.mediaPool = [video, tone]
        project.append(video)
        project.append(tone)
        let resolve = fixture.resolver(project)
        let source = project
        let sound = fixture.root.appending(path: tone.relativePath)
        let url = fixture.root.appending(path: "shared.mp4")
        let pool = CooperativePool.occupy(leaving: Self.free)
        defer { pool.release() }
        let clock = ContinuousClock()
        let began = clock.now
        // As in the hosted run: one export and audio scans, here one more reader than free threads.
        try await withThrowingTaskGroup(of: Void.self) { group in
            group.addTask {
                try await HardwareExporter.export(project: source, resolveURL: resolve, codec: .h264, canvas: .square1x1,
                                                  fps: .fps24, destinationURL: url) { _, _ in }
            }
            for _ in 0..<Self.free { group.addTask { _ = try await AudioAnalysis.scan(sound, start: 0, end: 2) } }
            try await group.waitForAll()
        }
        let elapsed = began.duration(to: clock.now)
        let held = pool.release()
        print("Pool: export and \(Self.free) scans with \(pool.parked) cooperative threads parked: \(elapsed)")
        #expect(held, "The export and scans finished only after the parked threads gave up")
        let movie = AVURLAsset(url: url)
        #expect(try await movie.loadTracks(withMediaType: .audio).count == 1)
        #expect(abs(try await movie.load(.duration).seconds - source.totalDuration) < 0.05)
    }

    @Test func concurrentTimelinesReadTheSameBundledTrack() async throws {
        async let a = CompositionBuilder.backgroundMovie()
        async let b = CompositionBuilder.backgroundMovie()
        let (first, second) = try await (a, b)
        #expect(first == second)
        #expect(first.lastPathComponent == "TitleBackground.mov")
        let movie = AVURLAsset(url: first)
        let tracks = try await movie.loadTracks(withMediaType: .video)
        let track = try #require(tracks.first)
        let size = try await track.load(.naturalSize)
        #expect(size == CGSize(width: 64, height: 64))
        #expect(try await movie.load(.duration).seconds == 1)
        let generator = AVAssetImageGenerator(asset: movie)
        let frame = try await generator.image(at: .zero).image
        #expect(frame.width == 64 && frame.height == 64)
    }
}

/// Parks Swift cooperative threads in a blocking wait, so a test on a 12-core Mac sees as few free
/// threads as a hosted runner. Parked threads let go when released, or give up after `seconds`,
/// so a regression fails instead of holding the run forever.
final class CooperativePool: Sendable {
    private let gate = DispatchSemaphore(value: 0)
    private let open = Mutex(true)
    private let gaveUp = Mutex(0)
    let parked: Int

    /// Free cooperative threads in this process: one per processor, less any parked for the whole
    /// run by CS_POOL_THREADS.
    static var available: Int { processLimit ?? ProcessInfo.processInfo.activeProcessorCount }

    /// Two minutes is well past the slowest passing run (35 seconds with one thread for the whole
    /// suite) and inside the three-minute test limit.
    static func occupy(leaving free: Int, seconds: Double = 120) -> CooperativePool {
        CooperativePool(parking: max(0, available - free), seconds: seconds)
    }

    private init(parking count: Int, seconds: Double) {
        parked = count
        let started = DispatchSemaphore(value: 0)
        for _ in 0..<count {
            Task.detached { [self] in
                started.signal()
                if !blockingWait(gate, seconds: seconds) { gaveUp.withLock { $0 += 1 } }
            }
        }
        // Return once they hold their threads. Other tests can delay that; give up after ten seconds.
        for _ in 0..<count where !blockingWait(started, seconds: 10) { break }
    }

    /// Lets the parked threads go. Returns true if none had given up first, so work that finished
    /// before this call ran without them. Later calls do nothing and return true.
    @discardableResult func release() -> Bool {
        guard open.withLock({ was in defer { was = false }; return was }) else { return true }
        let held = gaveUp.withLock { $0 == 0 }
        for _ in 0..<parked { gate.signal() }
        return held
    }

    /// CS_POOL_THREADS=3 leaves three cooperative threads for the whole run, like a hosted runner.
    /// Fixture() applies it the first time a test creates one.
    static let processLimit: Int? = {
        guard let limit = Int(ProcessInfo.processInfo.environment["CS_POOL_THREADS"] ?? ""),
              limit >= 1, limit < ProcessInfo.processInfo.activeProcessorCount else { return nil }
        _ = CooperativePool(parking: ProcessInfo.processInfo.activeProcessorCount - limit, seconds: .infinity)
        print("Cooperative pool limited to \(limit) of \(ProcessInfo.processInfo.activeProcessorCount) threads")
        return limit
    }()
}

private func blockingWait(_ semaphore: DispatchSemaphore, seconds: Double) -> Bool {
    semaphore.wait(timeout: seconds.isFinite ? .now() + seconds : .distantFuture) == .success
}


@Suite(.hangGuard)
struct SampleReadsTests {
    /// Simulate AVFoundation acknowledging cancellation before its synchronous read returns.
    private final class HeldOutput: AVAssetReaderTrackOutput {
        let resumeRead = DispatchSemaphore(value: 0)
        let cancelled = Mutex(false)
        let finished = Mutex(false)
        weak var watch: ReaderWatch?

        override func copyNextSampleBuffer() -> CMSampleBuffer? {
            watch?.release()
            cancelled.withLock { $0 = true }
            _ = resumeRead.wait(timeout: .now() + 5)
            finished.withLock { $0 = true }
            return nil
        }
    }

    @Test func cancelledReadKeepsReaderAliveUntilWorkerReturns() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let tone = try fixture.tone("cancel-read", duration: 1)
        let asset = AVURLAsset(url: fixture.root.appending(path: tone.relativePath))
        let track = try #require(try await asset.loadTracks(withMediaType: .audio).first)
        let output = HeldOutput(track: track, outputSettings: nil)
        defer { output.resumeRead.signal() }
        weak var owner: AVAssetReader?
        do {
            let reader = try AVAssetReader(asset: asset)
            reader.add(output)
            owner = reader
            let reads = SampleReads("cancel-read")
            try #require(await reads.start(reader))
            let watch = ReaderWatch(reader: reader, limit: .seconds(60), reads: reads)
            output.watch = watch
            let sample = await reads.next(output)
            #expect(sample == nil)
            #expect(!watch.happened)
        }
        // release() resumes the caller before it finishes cancelling the reader.
        for _ in 0..<200 where !output.cancelled.withLock({ $0 }) { try await Task.sleep(for: .milliseconds(10)) }
        try #require(output.cancelled.withLock { $0 })
        #expect(!output.finished.withLock { $0 })
        #expect(owner != nil)
        output.resumeRead.signal()
        for _ in 0..<200 where owner != nil { try await Task.sleep(for: .milliseconds(10)) }
        #expect(owner == nil)
    }
}

@Suite(.serialized, .hangGuard)
struct CompositorCancellationTests {
    @Test func exactlyOneCallerStopsTheReader() {
        let calls = Mutex(0)
        let watch = ReaderWatch(limit: .seconds(600)) { calls.withLock { $0 += 1 } }
        watch.release(after: .seconds(600))
        #expect(calls.withLock { $0 } == 0)
        DispatchQueue.concurrentPerform(iterations: 96) { index in
            watch.release(after: index.isMultiple(of: 2) ? .zero : .nanoseconds(1))
        }
        watch.release()
        #expect(calls.withLock { $0 } == 1)
    }

    /// The two-minute limit measures work, so a Mac that slept through it must not end an export.
    @Test func timeAsleepIsNotAStall() {
        let calls = Mutex(0), awake = Mutex(Duration.zero)
        let watch = ReaderWatch(limit: .seconds(120), now: { awake.withLock { $0 } }) { calls.withLock { $0 += 1 } }
        // Asleep for hours: the awake clock does not move.
        watch.release(after: .seconds(120))
        #expect(calls.withLock { $0 } == 0 && !watch.happened)
        awake.withLock { $0 = .seconds(119) }
        watch.release(after: .seconds(120))
        #expect(calls.withLock { $0 } == 0)
        watch.progressed()
        awake.withLock { $0 += .seconds(119) }
        watch.release(after: .seconds(120))
        #expect(calls.withLock { $0 } == 0)
        // Two awake minutes without a sample is a real stall.
        awake.withLock { $0 += .seconds(1) }
        watch.release(after: .seconds(120))
        #expect(calls.withLock { $0 } == 1 && watch.happened)
    }

    /// Automatic captions stop after two minutes of work. Time asleep must not use up that limit.
    @Test func timeAsleepDoesNotEndCaptions() async throws {
        // The wait wakes three times. The Mac was asleep for most of the first two.
        let readings = Mutex([Duration.zero, .milliseconds(1), .milliseconds(12), .milliseconds(20)])
        try await ReaderWatch.waitAwake(.milliseconds(20)) { readings.withLock { $0.removeFirst() } }
        #expect(readings.withLock { $0 }.isEmpty)
    }

    /// `systemUptime` leaves out the time this Mac has slept since it started.
    @Test func theStallClockPausesDuringSleep() {
        let clock = Double(ReaderWatch.awakeTime() / .milliseconds(1)) / 1000
        #expect(abs(clock - ProcessInfo.processInfo.systemUptime) < 5)
    }

    @Test func cancelWaitsForTheCurrentFrameAndDiscardsTheQueue() throws {
        let compositor = VideoCompositor()
        let active = DispatchSemaphore(value: 0)
        let release = DispatchSemaphore(value: 0)
        let entered = DispatchSemaphore(value: 0)
        let returned = DispatchSemaphore(value: 0)
        let results = Mutex<[Bool]>([])
        compositor.schedule { draw in
            active.signal()
            _ = release.wait(timeout: .now() + 5)
            results.withLock { $0.append(draw) }
        }
        try #require(active.wait(timeout: .now() + 2) == .success)
        compositor.schedule { draw in results.withLock { $0.append(draw) } }
        DispatchQueue.global().async {
            entered.signal()
            compositor.cancelAllPendingVideoCompositionRequests()
            returned.signal()
        }
        try #require(entered.wait(timeout: .now() + 2) == .success)
        let early = returned.wait(timeout: .now() + 0.1)
        release.signal()
        #expect(early == .timedOut)
        if early == .timedOut { try #require(returned.wait(timeout: .now() + 2) == .success) }
        #expect(results.withLock { $0 } == [true, false])
        compositor.schedule { draw in
            results.withLock { $0.append(draw) }
            active.signal()
        }
        try #require(active.wait(timeout: .now() + 2) == .success)
        #expect(results.withLock { $0 } == [true, false, true])
    }
}
