import AVFoundation
import Foundation
import Synchronization
import Testing
@testable import ClipShadows

/// The cancellation controller never blocks a cooperative thread. Only the reader's
/// private dispatch queue waits, after AVFoundation has returned a real sample or EOF.
@Suite(.serialized, .hangGuard)
struct ReaderLifecycleTests {
    private enum Boundary: Int, CaseIterable, Sendable {
        case complete, first, middle, eof, repeated, restart, interrupted, nativeRace

        func hold(_ index: Int, eof: Bool, decoded: Int, total: Int) -> Bool {
            switch self {
            case .complete: false
            case .first, .restart, .repeated: index == 1 && !eof
            case .middle, .interrupted: decoded >= total / 2 && decoded < total && !eof
            case .eof: eof
            case .nativeRace: index == 2
            }
        }
    }

    private struct Counts {
        var calls = 0, returned = 0, completed = 0, late = 0, cancellations = 0, decoded = 0
        var nativeReturns = 0
        var timedOut = false
    }

    private final class Control: Sendable {
        let boundary: Boundary
        let frames: Int
        let entered = AsyncStream<Void>.makeStream()
        let resume = DispatchSemaphore(value: 0)
        let counts = Mutex(Counts())
        init(_ boundary: Boundary, seconds: Int = 4) {
            self.boundary = boundary
            self.frames = seconds * 48_000
        }
    }

    /// Only a weak reference crosses back to the controller, never a live reader handle.
    private final class Witness: @unchecked Sendable {
        private weak var owner: AVAssetReader?
        private weak var worker: SampleReads?
        private weak var watch: ReaderWatch?
        private weak var output: AVAssetReaderOutput?
        init(_ reader: AVAssetReader, worker: SampleReads? = nil, watch: ReaderWatch? = nil,
             output: AVAssetReaderOutput? = nil) {
            owner = reader
            self.worker = worker
            self.watch = watch
            self.output = output
        }
        var alive: Bool { owner != nil }
        // A queued read or stop operation holds its SampleReads until it exits.
        var drained: Bool { worker == nil }
        var remaining: String {
            "reader=\(alive) worker=\(!drained) watch=\(watch != nil) output=\(output != nil)"
        }
    }

    private class TrackedReader: AVAssetReader {
        var control: Control!
        override func cancelReading() {
            control.counts.withLock { $0.cancellations += 1 }
            super.cancelReading()
        }
    }

    /// Simulate a slow start returning successfully after the consumer cancelled.
    private final class StartingReader: TrackedReader {
        override func startReading() -> Bool {
            let started = super.startReading()
            control.entered.continuation.yield(())
            if control.resume.wait(timeout: .now() + 5) == .timedOut {
                control.counts.withLock { $0.timedOut = true }
            }
            return started
        }
    }

    private final class ControlledOutput: AVAssetReaderTrackOutput {
        // Set once before handing the output to the read queue.
        var control: Control!

        override func copyNextSampleBuffer() -> CMSampleBuffer? {
            let c = control!
            let index = c.counts.withLock {
                if $0.completed != 0 { $0.late += 1 }
                $0.calls += 1
                return $0.calls
            }
            defer { c.counts.withLock { $0.returned += 1 } }
            let race = c.boundary == .nativeRace && index == 2
            if race { c.entered.continuation.yield(()) }
            let sample = super.copyNextSampleBuffer()
            let decoded = c.counts.withLock {
                $0.nativeReturns += 1
                let before = $0.decoded
                $0.decoded += sample?.numSamples ?? 0
                return before
            }
            if c.boundary.hold(index, eof: sample == nil, decoded: decoded, total: c.frames) {
                if !race { c.entered.continuation.yield(()) }
                if c.resume.wait(timeout: .now() + 15) == .timedOut {
                    c.counts.withLock { $0.timedOut = true }
                }
                // Simulated short read while cancelling, distinct from genuine EOF.
                if c.boundary == .interrupted { return nil }
            }
            return sample
        }
    }

    private static func consume(_ url: URL, control: Control, trackCancellation: Bool = false) async throws -> Witness {
        defer {
            control.counts.withLock { $0.completed += 1 }
            control.entered.continuation.finish()
        }
        let asset = AVURLAsset(url: url)
        let track = try #require(try await asset.loadTracks(withMediaType: .audio).first)
        let reader: AVAssetReader
        if trackCancellation {
            let tracked = try TrackedReader(asset: asset)
            tracked.control = control
            reader = tracked
        } else {
            reader = try AVAssetReader(asset: asset)
        }
        let output = ControlledOutput(track: track, outputSettings: nil)
        output.control = control
        reader.add(output)
        let reads = SampleReads("lifecycle")
        try #require(await reads.start(reader))
        let watch = ReaderWatch(reader: reader, limit: .seconds(60), reads: reads)
        defer { watch.release() }
        let witness = Witness(reader, worker: reads, watch: watch, output: output)
        var frames = 0
        try await withTaskCancellationHandler {
            while let sample = await reads.next(output) {
                try #require(!Task.isCancelled, "A held sample reached the consumer after cancellation")
                // AVFoundation can also deliver a zero-frame timing marker. EOF is nil.
                if sample.numSamples > 0 { try #require(sample.dataBuffer != nil) }
                frames += sample.numSamples
                watch.progressed()
            }
        } onCancel: {
            watch.release()
        }
        if control.boundary == .complete {
            try #require(!Task.isCancelled && reader.status == .completed)
            try #require(frames == control.frames)
        } else {
            try #require(Task.isCancelled && !watch.happened)
            if control.boundary == .eof { try #require(frames == control.frames) }
            if control.boundary == .first { try #require(frames == 0) }
            if control.boundary == .middle || control.boundary == .interrupted {
                try #require(frames >= control.frames / 2 && frames < control.frames)
            }
            // A stopped reader cannot re-enter the output, even before its worker drains.
            let afterStop = await reads.next(output)
            try #require(afterStop == nil)
        }
        return witness
    }

    private static func exercise(_ url: URL, at boundary: Boundary, iteration: Int, seconds: Int = 4) async throws {
        let control = Control(boundary, seconds: seconds)
        let consumer = Task { try await consume(url, control: control) }
        defer { control.resume.signal(); consumer.cancel() }
        var reached = 0
        for await _ in control.entered.stream {
            reached += 1
            consumer.cancel()
            if boundary == .repeated {
                for _ in 0..<8 { consumer.cancel() }
            }
        }
        let owner = try await consumer.value
        try #require(reached == (boundary == .complete ? 0 : 1), "iteration \(iteration), \(boundary)")
        if reached == 1 {
            let held = owner.alive
            try #require(held, "Reader disappeared while its output was still in use")
            try #require(control.counts.withLock { $0.calls == $0.returned + 1 })
            if boundary == .restart {
                let restarted = try await AudioAnalysis.scan(url, start: 0, end: 1)
                try #require((restarted.peaks.max() ?? 0) > 0.4)
            }
        }
        control.resume.signal()
        let deadline = ContinuousClock.now + .seconds(5)
        while (!owner.drained || owner.alive) && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(1))
        }
        let drained = owner.drained, released = !owner.alive
        let result = control.counts.withLock { $0 }
        if !drained || !released {
            print("reader-release iteration=\(iteration) boundary=\(boundary) drained=\(drained) released=\(released) \(owner.remaining) \(result)")
        }
        try #require(drained && released, "Reader or queue retained in iteration \(iteration), \(boundary)")
        try #require(result.calls == result.returned && result.late == 0)
        try #require(result.completed == 1 && !result.timedOut)
    }

    /// One full permutation per block. The seed controls both order and grouping.
    @Test func concurrentReadersReleaseAfterEachConsumer() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let tone = try fixture.tone("reader", duration: 4)
        let url = fixture.root.appending(path: tone.relativePath)
        let env = ProcessInfo.processInfo.environment
        let count = try #require(Int(env["CS_READER_TRIALS"] ?? "8"))
        try #require((8...100_000).contains(count))
        let seed = try #require(UInt64(env["CS_READER_SEED"] ?? "2503"))
        var random = SplitMix(seed: seed)
        var cases = Boundary.allCases
        var completed = 0
        print("reader-lifecycle seed=\(seed) requested=\(count)")
        for first in stride(from: 0, to: count, by: 4) {
            if first.isMultiple(of: cases.count) { cases.shuffle(using: &random) }
            try await withThrowingTaskGroup(of: Void.self) { group in
                for i in first..<min(count, first + 4) {
                    let point = cases[i % cases.count]
                    group.addTask { try await Self.exercise(url, at: point, iteration: i) }
                }
                for try await _ in group { completed += 1 }
            }
            if completed.isMultiple(of: 100) { print("reader-lifecycle progress=\(completed)") }
        }
        try #require(completed == count)
        print("reader-lifecycle seed=\(seed) completed=\(completed)")
    }

    @Test func stoppedQueueDoesNotStartAReader() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let tone = try fixture.tone("before", duration: 1)
        let asset = AVURLAsset(url: fixture.root.appending(path: tone.relativePath))
        let track = try #require(try await asset.loadTracks(withMediaType: .audio).first)
        let reader = try AVAssetReader(asset: asset)
        reader.add(AVAssetReaderTrackOutput(track: track, outputSettings: nil))
        defer { if reader.status == .reading { reader.cancelReading() } }
        let reads = SampleReads("before")
        reads.stop()
        let started = await reads.start(reader)
        #expect(!started && reader.status == .unknown)
    }

    @Test(arguments: [false, true]) func nativeCancellationWaitsForTheWorkerOrItsDeadline(stalled: Bool) async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let tone = try fixture.tone("deferred-stop", duration: 4)
        let url = fixture.root.appending(path: tone.relativePath)
        let control = Control(.first)
        let consumer = Task { try await Self.consume(url, control: control, trackCancellation: true) }
        defer { control.resume.signal(); consumer.cancel() }
        for await _ in control.entered.stream {
            consumer.cancel()
            consumer.cancel()
        }
        let owner = try await consumer.value
        let held = control.counts.withLock { $0 }
        try #require(held.calls == 1 && held.returned == 0 && held.completed == 1)
        #expect(held.cancellations == 0, "Native cancellation overlapped an active read")
        if stalled {
            // Without a bounded fallback the worker never receives a native stop here.
            let deadline = ContinuousClock.now + .seconds(3)
            while control.counts.withLock({ $0.cancellations == 0 }) && ContinuousClock.now < deadline {
                try await Task.sleep(for: .milliseconds(10))
            }
            #expect(control.counts.withLock { $0.cancellations == 1 && $0.returned == 0 })
            #expect(owner.alive)
        }
        control.resume.signal()
        let deadline = ContinuousClock.now + .seconds(5)
        while (!owner.drained || owner.alive) && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(1))
        }
        #expect(owner.drained && !owner.alive)
        let final = control.counts.withLock { $0 }
        #expect(final.cancellations == 1 && final.returned == 1 && final.late == 0 && !final.timedOut)
    }

    @Test func cancellingDuringStartupReleasesConsumerBeforeWorkerAndStopsOnce() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let tone = try fixture.tone("slow-start", duration: 1)
        let url = fixture.root.appending(path: tone.relativePath)
        let control = Control(.first)
        let operation = Task {
            defer { control.entered.continuation.finish() }
            let asset = AVURLAsset(url: url)
            let track = try #require(try await asset.loadTracks(withMediaType: .audio).first)
            let reader = try StartingReader(asset: asset)
            reader.control = control
            reader.add(AVAssetReaderTrackOutput(track: track, outputSettings: nil))
            let reads = SampleReads("startup")
            let started = await reads.start(reader)
            return (started, Witness(reader))
        }
        defer { control.resume.signal(); operation.cancel() }
        var reached = 0
        for await _ in control.entered.stream {
            reached += 1
            operation.cancel()
            operation.cancel()
        }
        let (started, owner) = try await operation.value
        #expect(reached == 1 && !started && owner.alive)
        control.resume.signal()
        let deadline = ContinuousClock.now + .seconds(3)
        while owner.alive && ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(1)) }
        #expect(!owner.alive)
        let counts = control.counts.withLock { $0 }
        #expect(!counts.timedOut && counts.cancellations == 1)
    }

    @Test func stoppedWorkerReleasesItsOwnerEvenIfTheQueueIsStillReferenced() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let tone = try fixture.tone("retained-queue", duration: 1)
        let url = fixture.root.appending(path: tone.relativePath)
        let reads = SampleReads("retained-queue")
        func readOne() async throws -> Witness {
            let asset = AVURLAsset(url: url)
            let track = try #require(try await asset.loadTracks(withMediaType: .audio).first)
            let reader = try AVAssetReader(asset: asset)
            let output = AVAssetReaderTrackOutput(track: track, outputSettings: nil)
            reader.add(output)
            try #require(await reads.start(reader))
            let watch = ReaderWatch(reader: reader, limit: .seconds(60), reads: reads)
            defer { watch.release() }
            let sample = await reads.next(output)
            try #require(sample != nil)
            return Witness(reader)
        }
        let owner = try await readOne()
        let deadline = ContinuousClock.now + .seconds(3)
        while owner.alive && ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(1)) }
        #expect(!owner.alive)
        withExtendedLifetime(reads) {}
    }

    @Test func cancelledConsumerCannotGetCachedPeaksOrAReadError() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let tone = try fixture.tone("cache", duration: 1)
        let url = fixture.root.appending(path: tone.relativePath)
        let previews = MediaPreviews()
        let peaks = try await previews.waveform(for: tone, url: url)
        let cached = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await previews.waveform(for: tone, url: url)
        }
        await #expect(throws: CancellationError.self) { try await cached.value }
        let bad = fixture.root.appending(path: "unreadable.wav")
        try Data("invalid audio".utf8).write(to: bad)
        let failed = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await AudioAnalysis.scan(bad, start: 0, end: 1)
        }
        await #expect(throws: CancellationError.self) { try await failed.value }
        do {
            _ = try await AudioAnalysis.scan(bad, start: 0, end: 1)
            Issue.record("A corrupt WAV produced a successful scan")
        } catch {
            #expect(!(error is CancellationError))
        }
        #expect(try await previews.waveform(for: tone, url: url) == peaks)
    }

    @Test func longMediaFullyDecodesAfterAnInterruption() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let tone = try fixture.tone("long-reader", duration: 300, silence: 145..<155)
        let url = fixture.root.appending(path: tone.relativePath)
        try await Self.exercise(url, at: .middle, iteration: 0, seconds: 300)
        let scan = try await AudioAnalysis.scan(url, start: 0, end: 300)
        #expect(scan.peaks.count == 4096 && scan.peaks.allSatisfy { $0.isFinite })
        #expect((scan.peaks.max() ?? 0) > 0.4)
        try #require(scan.ranges.count == 2)
        #expect(abs(scan.ranges[0].end - 145.08) < 0.05)
        #expect(abs(scan.ranges[1].start - 154.92) < 0.05)
        #expect(abs(scan.ranges[1].end - 300) < 0.05)
    }
}
