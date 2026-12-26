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
        var starts = 0, cancelReturns = 0
        var cancelTime: ContinuousClock.Instant?
        var timedOut = false
    }

    private final class Control: Sendable {
        let boundary: Boundary
        let frames: Int
        let entered = AsyncStream<Void>.makeStream()
        let resume = DispatchSemaphore(value: 0)
        let holdCancellation: Bool
        let finishCancellation = DispatchSemaphore(value: 0)
        let counts = Mutex(Counts())
        init(_ boundary: Boundary, seconds: Int = 4, holdCancellation: Bool = false) {
            self.boundary = boundary
            self.frames = seconds * 48_000
            self.holdCancellation = holdCancellation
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
        #if DEBUG
        func releaseAndDrain(_ gate: DispatchSemaphore) async -> Bool {
            guard let worker else { return false }
            gate.signal()
            await worker.drainQueuedWork()
            return true
        }
        #endif
        var remaining: String {
            "reader=\(alive) worker=\(!drained) watch=\(watch != nil) output=\(output != nil)"
        }
    }

    private class TrackedReader: AVAssetReader {
        var control: Control!
        override func startReading() -> Bool {
            control.counts.withLock { $0.starts += 1 }
            return super.startReading()
        }
        override func cancelReading() {
            let first = control.counts.withLock {
                $0.cancellations += 1
                $0.cancelTime = .now
                return $0.cancellations == 1
            }
            if control.holdCancellation {
                // Count a duplicate without issuing two actual framework cancels.
                guard first else { return }
                if control.finishCancellation.wait(timeout: .now() + 10) == .timedOut {
                    control.counts.withLock { $0.timedOut = true }
                }
            }
            super.cancelReading()
            control.counts.withLock { $0.cancelReturns += 1 }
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

    private static func exercise(_ url: URL, at boundary: Boundary, iteration: Int, seconds: Int = 4,
                                 interruptAtBarrier: Control? = nil) async throws {
        let control = interruptAtBarrier ?? Control(boundary, seconds: seconds)
        let consumer = Task { try await consume(url, control: control) }
        defer { control.resume.signal(); consumer.cancel() }
        // A timeout also ends AsyncStream iteration. Do not await a consumer
        // that is still held at the very barrier we stopped observing.
        let (owner, reached) = try await withTaskCancellationHandler {
            var reached = 0
            for await _ in control.entered.stream {
                reached += 1
                if interruptAtBarrier != nil {
                    withUnsafeCurrentTask { $0?.cancel() }
                    break
                }
                consumer.cancel()
                if boundary == .repeated {
                    for _ in 0..<8 { consumer.cancel() }
                }
            }
            let owner = try await consumer.value
            try Task.checkCancellation()
            return (owner, reached)
        } onCancel: {
            consumer.cancel()
            control.resume.signal()
        }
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

    @Test func cancellingTheObserverReleasesItsHeldConsumer() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let tone = try fixture.tone("interrupted-observer", duration: 4)
        let url = fixture.root.appending(path: tone.relativePath)
        let control = Control(.first, seconds: 4)
        let observer = Task {
            try await Self.exercise(url, at: .first, iteration: 0, interruptAtBarrier: control)
        }
        await #expect(throws: CancellationError.self) { try await observer.value }
        let deadline = ContinuousClock.now + .seconds(5)
        while control.counts.withLock({ $0.returned == 0 }) && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(1))
        }
        let result = control.counts.withLock { $0 }
        #expect(result.completed == 1 && !result.timedOut)
        #expect(result.calls == 1 && result.returned == 1 && result.late == 0)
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

    #if DEBUG
    /// Hold the deadline winner before it changes AVFoundation's reading status.
    /// Run the ordinary queued cancellation to completion while it can still compete.
    @Test func queuedStopCannotCancelAgainWhileTheDeadlineWinnerIsBlocked() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let tone = try fixture.tone("claim", duration: 4)
        let url = fixture.root.appending(path: tone.relativePath)
        let control = Control(.first, holdCancellation: true)
        let consumer = Task { try await Self.consume(url, control: control, trackCancellation: true) }
        defer { control.finishCancellation.signal(); control.resume.signal(); consumer.cancel() }
        for await _ in control.entered.stream { consumer.cancel() }
        let owner = try await consumer.value
        let deadline = ContinuousClock.now + .seconds(3)
        while control.counts.withLock({ $0.cancellations == 0 }) && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(2))
        }
        let held = control.counts.withLock { $0 }
        try #require(held.cancellations == 1 && held.cancelReturns == 0 && held.returned == 0)
        try #require(await owner.releaseAndDrain(control.resume))
        let contended = control.counts.withLock { $0 }
        #expect(contended.cancellations == 1 && contended.cancelReturns == 0 && contended.returned == 1)
        #expect(owner.alive)
        control.finishCancellation.signal()
        let end = ContinuousClock.now + .seconds(5)
        while (!owner.drained || owner.alive) && ContinuousClock.now < end {
            try await Task.sleep(for: .milliseconds(1))
        }
        #expect(owner.drained && !owner.alive)
        let final = control.counts.withLock { $0 }
        #expect(final.cancellations == 1 && final.cancelReturns == 1 && final.completed == 1)
        #expect(final.calls == 1 && final.returned == 1 && final.late == 0 && !final.timedOut)
    }

    /// Trap a late output dispatch without asking AVFoundation to read a cancelled reader.
    private final class EntryOutput: AVAssetReaderTrackOutput {
        var control: Control!
        override func copyNextSampleBuffer() -> CMSampleBuffer? {
            let late = control.counts.withLock {
                $0.calls += 1
                if $0.completed > 0 { $0.late += 1 }
                return $0.completed > 0 || $0.cancellations > 0
            }
            return late ? nil : super.copyNextSampleBuffer()
        }
    }

    enum Entry: CaseIterable, Sendable { case startup, read, deadline }

    @Test(arguments: Entry.allCases) func stopBeforeNativeEntry(_ point: Entry) async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let tone = try fixture.tone("entry", duration: 2)
        let url = fixture.root.appending(path: tone.relativePath)
        let control = Control(.first)
        let consumer = Task {
            defer {
                control.counts.withLock { $0.completed += 1 }
                control.entered.continuation.finish()
            }
            let asset = AVURLAsset(url: url)
            let track = try #require(try await asset.loadTracks(withMediaType: .audio).first)
            let reader = try TrackedReader(asset: asset)
            reader.control = control
            let output = EntryOutput(track: track, outputSettings: nil)
            output.control = control
            reader.add(output)
            let reads = SampleReads.$probe.withValue({ _, event in
                switch (point, event) {
                case (.startup, .beforeStart), (.read, .beforeRead), (.deadline, .beforeRead):
                    control.entered.continuation.yield(())
                    if control.resume.wait(timeout: .now() + 10) == .timedOut {
                        control.counts.withLock { $0.timedOut = true }
                    }
                default: break
                }
            }) { SampleReads("entry") }
            let witness = Witness(reader, worker: reads, output: output)
            let started = await reads.start(reader)
            if point == .startup { return (started, witness) }
            try #require(started)
            let watch = ReaderWatch(reader: reader, limit: .seconds(60), reads: reads)
            defer { watch.release() }
            let delivered = await withTaskCancellationHandler {
                await reads.next(output) != nil
            } onCancel: {
                watch.release()
            }
            return (delivered, witness)
        }
        defer { control.resume.signal(); consumer.cancel() }
        var reached = 0
        var requested = ContinuousClock.now
        for await _ in control.entered.stream {
            reached += 1
            requested = .now
            consumer.cancel()
            consumer.cancel()
        }
        let (delivered, owner) = try await consumer.value
        try #require(reached == 1 && !delivered && !owner.drained)
        try #require(control.counts.withLock { $0.completed == 1 && $0.calls == 0 && !$0.timedOut })
        if point == .deadline {
            let deadline = requested + .seconds(3)
            while control.counts.withLock({ $0.cancelReturns == 0 }) && ContinuousClock.now < deadline {
                try await Task.sleep(for: .milliseconds(2))
            }
            let held = control.counts.withLock { $0 }
            let cancelled = try #require(held.cancelTime)
            #expect(cancelled >= requested + .seconds(1))
            #expect(held.cancellations == 1 && held.cancelReturns == 1 && held.calls == 0)
            #expect(owner.alive && !owner.drained)
        }
        control.resume.signal()
        let deadline = ContinuousClock.now + .seconds(5)
        while (!owner.drained || owner.alive) && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(1))
        }
        #expect(owner.drained && !owner.alive)
        let result = control.counts.withLock { $0 }
        let expected = point == .startup ? 0 : 1
        #expect(result.starts == expected && result.calls == 0 && result.late == 0)
        #expect(result.cancellations == expected && result.cancelReturns == expected)
        #expect(result.completed == 1 && !result.timedOut)
    }

    @Test(arguments: [false, true]) func cancelAtTrackLoadReturn(malformed: Bool) async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let tone = try fixture.tone("track", duration: 1)
        let url = fixture.root.appending(path: tone.relativePath)
        if malformed { try Data("not a waveform".utf8).write(to: url, options: .atomic) }
        let returns = Mutex(0)
        let scan = Task {
            try await AudioAnalysis.$didLoadTracks.withValue({
                returns.withLock { $0 += 1 }
                withUnsafeCurrentTask { $0?.cancel() }
            }) { try await AudioAnalysis.scan(url, start: 0, end: 1) }
        }
        await #expect(throws: CancellationError.self) { try await scan.value }
        #expect(returns.withLock { $0 } == 1)
    }
    #endif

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
