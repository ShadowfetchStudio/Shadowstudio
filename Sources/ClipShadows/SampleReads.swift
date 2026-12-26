import AVFoundation
import Synchronization

/// Runs blocking `AVAssetReaderOutput.copyNextSampleBuffer` calls on a serial dispatch queue,
/// never on a Swift cooperative thread.
///
/// AVFoundation's readers need a free cooperative thread to make progress. On macOS 27 a reader on
/// a plain thread delivered nothing while every cooperative thread was blocked, and finished as
/// soon as one was released. The pool has one thread per processor, three on a hosted CI runner,
/// so a synchronous read on a cooperative thread deadlocks once that many reads wait together.
/// A serial queue gets its own thread, and the caller suspends until the sample arrives.
final class SampleReads: @unchecked Sendable {
    private let queue: DispatchQueue
    // Only accessed on queue. A cancelled caller and its ReaderWatch can both
    // go away while copyNextSampleBuffer is still using the reader's state.
    private var owner: AVAssetReader?

    private typealias Read = CheckedContinuation<Unchecked<CMSampleBuffer?>, Never>
    private struct State {
        var stopped = false
        var started = false
        var starting: CheckedContinuation<Bool, Never>?
        var waiting: Read?
    }
    private let state = Mutex(State())

    // AVFoundation can acknowledge cancellation without returning from a
    // pending read. The worker retains the reader and output until then.
    // Only the side that takes the continuation may resume the caller.
    func stop() {
        let pending = state.withLock { state -> State? in
            guard !state.stopped else { return nil }
            defer { state = State(stopped: true) }
            return state
        }
        guard let pending else { return }
        // Never drop the owner on the caller's thread or before the last native call returns.
        queue.async { [self] in owner = nil }
        pending.starting?.resume(returning: false)
        pending.waiting?.resume(returning: Unchecked(nil))
    }

    init(_ label: String) {
        queue = DispatchQueue(label: "studio.clipshadows.reads.\(label)", qos: .userInitiated)
    }

    /// Starts `reader` on the read queue so blocking AVFoundation setup stays off the cooperative pool.
    nonisolated(nonsending) func start(_ reader: AVAssetReader) async -> Bool {
        let reader = Unchecked(reader)
        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                let accepted = state.withLock { state in
                    guard !state.stopped, !state.started, state.starting == nil else { return false }
                    state.starting = continuation
                    return true
                }
                guard accepted else { continuation.resume(returning: false); return }
                queue.async { [self] in
                    guard !state.withLock({ $0.stopped }) else { return }
                    let started = reader.value.startReading()
                    if started { owner = reader.value }
                    let waiter = state.withLock { state -> CheckedContinuation<Bool, Never>? in
                        guard !state.stopped else { return nil }
                        state.started = started
                        defer { state.starting = nil }
                        return state.starting
                    }
                    if let waiter {
                        waiter.resume(returning: started)
                    } else if started && reader.value.status == .reading {
                        // Stop already released the caller, so there is no ReaderWatch to do this.
                        reader.value.cancelReading()
                    }
                }
            }
        } onCancel: {
            self.stop()
        }
    }

    /// The next sample, or nil at the end or once the reader stops. Calls for one reader must not
    /// overlap; each read finishes before the caller can ask for the next. The caller keeps its own
    /// isolation, so an output owned by the main actor can be read from there.
    nonisolated(nonsending) func next(_ output: AVAssetReaderOutput) async -> CMSampleBuffer? {
        let output = Unchecked(output)
        return await withCheckedContinuation { (continuation: CheckedContinuation<Unchecked<CMSampleBuffer?>, Never>) in
            let start = state.withLock { state in
                guard state.started, !state.stopped else { return false }
                precondition(state.waiting == nil)
                state.waiting = continuation
                return true
            }
            guard start else { continuation.resume(returning: Unchecked(nil)); return }
            queue.async { [self] in
                guard !state.withLock({ $0.stopped }) else { return }
                let sample = withExtendedLifetime(owner) { output.value.copyNextSampleBuffer() }
                let read = state.withLock { state -> Read? in
                    defer { state.waiting = nil }
                    return state.waiting
                }
                read?.resume(returning: Unchecked(sample))
            }
        }.value
    }
}

/// Cancels a reader when no sample has arrived for `limit` of awake time, or when its task is cancelled.
/// Releases the caller even if a read stays blocked. The check runs on a dispatch timer, so it fires
/// even when every cooperative thread is busy.
final class ReaderWatch: @unchecked Sendable {
    private static let watchQueue = DispatchQueue(label: "studio.clipshadows.reader-watch", qos: .utility)
    private let cancel: @Sendable () -> Void
    /// Time this Mac has been awake. A clock that includes sleep would end a healthy export on wake.
    static func awakeTime() -> Duration { .nanoseconds(Int64(clock_gettime_nsec_np(CLOCK_UPTIME_RAW))) }
    /// Waits until this Mac has been awake for `limit`. Waking early only starts the rest of the wait.
    static func waitAwake(_ limit: Duration, now: @Sendable () -> Duration = ReaderWatch.awakeTime) async throws {
        let end = now() + limit
        while case let left = end - now(), left > .zero { try await Task.sleep(for: left) }
    }
    private let now: @Sendable () -> Duration
    private let state: Mutex<(last: Duration, happened: Bool, stopped: Bool)>
    private let timer: DispatchSourceTimer

    convenience init(reader: AVAssetReader, limit: Duration, reads: SampleReads? = nil, compositor: VideoCompositor? = nil) {
        let target = Unchecked(reader)
        self.init(limit: limit) {
            reads?.stop()
            guard target.value.status == .reading else { return }
            // A reader may wait for its compositor to finish before forwarding
            // cancellation. Reject pending and late frames for this export.
            compositor?.stopExport()
            target.value.cancelReading()
        }
    }

    init(limit: Duration, now: @escaping @Sendable () -> Duration = ReaderWatch.awakeTime,
         cancel: @escaping @Sendable () -> Void) {
        self.cancel = cancel
        self.now = now
        state = Mutex((last: now(), happened: false, stopped: false))
        timer = DispatchSource.makeTimerSource(queue: Self.watchQueue)
        let poll = min(.seconds(1), limit / 4)
        let interval = DispatchTimeInterval.nanoseconds(Int(poll / .nanoseconds(1)))
        timer.schedule(deadline: .now() + interval, repeating: interval, leeway: .milliseconds(50))
        timer.setEventHandler { [weak self] in self?.release(after: limit) }
        timer.resume()
    }

    deinit { timer.cancel() }

    // A cancelled read can return before cancelReading() itself returns.
    // The timer, task and export cleanup must never cancel the same reader twice.
    func release(after limit: Duration = .zero) {
        let claimed = state.withLock { state in
            guard !state.stopped, now() - state.last >= limit else { return false }
            state.stopped = true
            state.happened = limit > .zero
            return true
        }
        guard claimed else { return }
        timer.cancel()
        cancel()
    }

    var happened: Bool { state.withLock { $0.happened } }
    func progressed() { state.withLock { $0.last = now() } }
}

/// Carries a value that is used by one party at a time across the read queue boundary.
private struct Unchecked<Value>: @unchecked Sendable {
    let value: Value
    init(_ value: Value) { self.value = value }
}
