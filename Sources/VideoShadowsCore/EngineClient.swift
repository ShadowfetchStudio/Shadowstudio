import Foundation

/// An error reported by the engine, or by the client when the engine cannot be reached.
public struct EngineError: Error, Sendable, Equatable, LocalizedError {
    public var code: String
    public var message: String

    public init(code: String, message: String) {
        self.code = code
        self.message = message
    }

    public var errorDescription: String? { message }

    public static let exited = EngineError(code: "engine_exited", message: "The Import engine stopped unexpectedly. It is restarting; try again in a moment.")
    public static let notRunning = EngineError(code: "not_running", message: "The Import engine is not running.")
    public static let timedOut = EngineError(code: "timeout", message: "The engine did not answer in time.")
    public static let malformed = EngineError(code: "malformed", message: "The engine sent a response the app could not read.")
}

/// A pushed engine event (`{"v":1,"event":…,"task":…,"data":…}`).
public struct EngineEvent: Sendable, Equatable {
    public var name: String
    public var task: String?
    public var data: JSONValue

    public init(name: String, task: String? = nil, data: JSONValue = [:]) {
        self.name = name
        self.task = task
        self.data = data
    }

    /// For `task.event`: the worker event type (`progress`, `job`, `candidate`, `result`, …).
    public var type: String? { data["type"]?.string }
}

public enum EngineState: Sendable, Equatable {
    case stopped
    case starting
    case running(HelloInfo)
    case restarting(attempt: Int, after: Double)
    case failed(String)

    public var isRunning: Bool { if case .running = self { return true }; return false }
}

public enum EngineMessage: Sendable, Equatable {
    case event(EngineEvent)
    case state(EngineState)
}

public struct EngineConfiguration: Sendable {
    public var executable: URL
    public var arguments: [String]
    public var environment: [String: String]
    public var clientName: String
    /// Delays before successive restarts after a crash; after the last one the engine is reported as failed.
    public var restartDelays: [Double]
    /// A crash-free run this long resets the restart counter.
    public var stableAfter: Double
    public var requestTimeout: Double
    public var helloTimeout: Double
    /// How long `stop()` waits after closing stdin before SIGTERM (then SIGKILL after a third of it).
    public var stopGrace: Double

    public init(executable: URL, arguments: [String] = ["--bridge"], environment: [String: String] = ProcessInfo.processInfo.environment,
                clientName: String = "VideoShadows", restartDelays: [Double] = [0.5, 1, 2, 4, 8], stableAfter: Double = 60,
                requestTimeout: Double = 120, helloTimeout: Double = 600, stopGrace: Double = 8) {
        self.stopGrace = stopGrace
        self.executable = executable
        self.arguments = arguments
        self.environment = environment
        self.clientName = clientName
        self.restartDelays = restartDelays
        self.stableAfter = stableAfter
        self.requestTimeout = requestTimeout
        self.helloTimeout = helloTimeout
    }
}

/// Thread-safe bookkeeping for one engine process, shared with Foundation callbacks.
private final class Session: @unchecked Sendable {
    let process: Process
    let input: DispatchIO
    let writer = DispatchQueue(label: "studio.import.input")
    let generation: Int
    private let lock = NSLock()
    private var exitWaiters: [UUID: CheckedContinuation<Bool, Never>] = [:]
    private var exited = false

    init(process: Process, stdin: FileHandle, generation: Int) {
        self.process = process
        input = DispatchIO(type: .stream, fileDescriptor: stdin.fileDescriptor, queue: writer) { _ in
            try? stdin.close()
        }
        self.generation = generation
    }

    func markExited() {
        let waiters = lock.withLock {
            exited = true
            defer { exitWaiters.removeAll() }
            return exitWaiters.values
        }
        for waiter in waiters { waiter.resume(returning: true) }
    }

    var hasExited: Bool { lock.withLock { exited } }

    // EOF and Stop can wait on the same process. A timeout belongs only to its
    // caller. Process termination is the only event that can satisfy every wait.
    func waitForExit(timeout: Double) async -> Bool {
        await withCheckedContinuation { done in
            let id = UUID()
            lock.lock()
            if exited {
                lock.unlock()
                done.resume(returning: true)
                return
            }
            exitWaiters[id] = done
            lock.unlock()
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout) { [weak self] in
                guard let self else { return }
                let waiter = self.lock.withLock { self.exitWaiters.removeValue(forKey: id) }
                waiter?.resume(returning: false)
            }
        }
    }
}

/// Talks to the Python engine over the JSON-lines bridge and keeps it alive.
///
/// - Starts the engine on demand (`start()` or the first `request`).
/// - Restarts it with backoff when it crashes; pending requests fail with `EngineError.exited`.
/// - `stop()` closes stdin (the engine cancels its tasks and exits), then escalates to SIGTERM and SIGKILL.
///   If the app itself dies, the engine sees stdin close and exits, and its workers watch their parent pid,
///   so no process outlives the app.
public actor EngineClient {
    // The single UI listener can stall while loading a project. A progress
    // sample may supersede the previous one, but never a result or completion.
    private nonisolated let ready = AsyncStream<Void>.makeStream(bufferingPolicy: .bufferingNewest(1))
    private var inbox: [(message: EngineMessage, bytes: Int)] = []
    private var outgoing: [(message: EngineMessage, bytes: Int)] = []
    private var queuedBytes = 0
    private var waitingReader: CheckedContinuation<Void, Never>?

    public nonisolated var messages: AsyncStream<EngineMessage> {
        let signals = ready.stream
        return AsyncStream(unfolding: { [weak self] in
            var iterator = signals.makeAsyncIterator()
            while !Task.isCancelled {
                if let next = await self?.takeMessage() { return next }
                if await iterator.next() == nil { return nil }
            }
            return nil
        })
    }

    private func takeMessage() -> EngineMessage? {
        if outgoing.isEmpty {
            swap(&outgoing, &inbox)
            outgoing.reverse()
        }
        guard let next = outgoing.popLast() else { return nil }
        queuedBytes -= next.bytes
        if !full { resumeReader() }
        return next.message
    }

    var waitingForConsumer: Bool { waitingReader != nil }

    private var full: Bool { inbox.count + outgoing.count >= 4096 || queuedBytes >= 8 * 1024 * 1024 }

    private func resumeReader() {
        waitingReader?.resume()
        waitingReader = nil
    }

    private func publish(_ message: EngineMessage, bytes: Int = 0) {
        if case .event(let event) = message, event.name == "task.event", event.type == "progress",
           case .event(let last) = inbox.last?.message, last.name == event.name, last.type == event.type,
           last.task == event.task, last.data["job_id"] == event.data["job_id"] {
            queuedBytes -= inbox.removeLast().bytes
        }
        let wake = inbox.isEmpty && outgoing.isEmpty
        inbox.append((message, bytes))
        queuedBytes += bytes
        if wake { ready.continuation.yield() }
    }

    private let configuration: EngineConfiguration

    private var session: Session?
    private var generation = 0
    private var nextID = 0
    private var pending: [String: CheckedContinuation<JSONValue, Error>] = [:]
    private var writing: Set<String> = []
    private var readerTask: Task<Void, Never>?
    private var startTask: Task<HelloInfo, Error>?
    private var restartTask: Task<Void, Never>?
    private var crashCount = 0
    private var startedAt = Date.distantPast
    private var stopping: Task<Void, Never>?
    private var reaping: Task<Void, Never>?
    private var closed = false
    public private(set) var state: EngineState = .stopped
    public private(set) var hello: HelloInfo?

    public init(configuration: EngineConfiguration) {
        self.configuration = configuration
        signal(SIGPIPE, SIG_IGN)
    }

    deinit {
        readerTask?.cancel()
        startTask?.cancel()
        restartTask?.cancel()
        waitingReader?.resume()
        waitingReader = nil
        let waiters = pending.values
        pending.removeAll()
        for waiter in waiters { waiter.resume(throwing: EngineError.notRunning) }
        ready.continuation.finish()
    }

    public var processIdentifier: Int32? {
        guard let session, !session.hasExited else { return nil }
        return session.process.processIdentifier
    }

    // MARK: Lifecycle

    @discardableResult
    public func start() async throws -> HelloInfo {
        guard !closed, stopping == nil else { throw EngineError.notRunning }
        if case .running(let info) = state { return info }
        if let startTask { return try await startTask.value }
        restartTask?.cancel()
        restartTask = nil
        let task = Task { () throws -> HelloInfo in
            defer { startTask = nil }
            do {
                try Task.checkCancellation()
                return try await launch()
            } catch {
                // EOF before hello may already have published a terminal failure or a restart.
                // Retain that decision, including its recovery instructions.
                if stopping == nil, restartTask == nil, case .starting = state {
                    await stopSession()
                    if stopping == nil { setState(.failed(error.localizedDescription)) }
                }
                throw error
            }
        }
        startTask = task
        return try await task.value
    }

    private func launch() async throws -> HelloInfo {
        guard !closed, stopping == nil else { throw EngineError.notRunning }
        setState(.starting)
        generation += 1
        let gen = generation
        let process = Process()
        process.executableURL = configuration.executable
        process.arguments = configuration.arguments
        var environment = configuration.environment
        environment["PYTHONUNBUFFERED"] = "1"
        environment["PYTHONIOENCODING"] = "utf-8"
        process.environment = environment
        let input = Pipe(), output = Pipe()
        process.standardInput = input
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice

        let session = Session(process: process, stdin: input.fileHandleForWriting, generation: gen)
        process.terminationHandler = { [weak session] _ in session?.markExited() }
        do {
            try process.run()
        } catch {
            throw EngineError(code: "launch_failed", message: "The Import engine could not start: \(error.localizedDescription)")
        }
        try? output.fileHandleForWriting.close()
        try? input.fileHandleForReading.close()
        self.session = session
        startedAt = Date()
        let reader = output.fileHandleForReading
        let readerFD = reader.fileDescriptor
        readerTask = Task.detached(priority: .userInitiated) { [weak self] in
            defer { try? reader.close() }
            let splitter = LineSplitter()
            while !Task.isCancelled {
                // Read one available chunk via POSIX read (avoids ObjC NSFileHandleOperationException
                // from FileHandle.availableData and returns immediately with whatever is buffered).
                let bytes: Data = await withCheckedContinuation { done in
                    DispatchQueue.global(qos: .userInitiated).async {
                        var buffer = [UInt8](repeating: 0, count: 65_536)
                        while true {
                            let count = Darwin.read(readerFD, &buffer, buffer.count)
                            if count > 0 {
                                done.resume(returning: Data(buffer[0..<count]))
                                return
                            }
                            if count < 0 && errno == EINTR { continue }
                            done.resume(returning: Data())
                            return
                        }
                    }
                }
                guard !bytes.isEmpty else { break }
                guard let self else { return }
                for line in splitter.append(bytes) {
                    guard await self.receive(line, generation: gen) else { return }
                }
            }
            if !Task.isCancelled { await self?.engineExited(generation: gen) }
        }
        let info: HelloInfo = try await send("hello", ["client": .string(configuration.clientName)], timeout: configuration.helloTimeout).decode()
        guard self.session === session, !closed, stopping == nil else { throw EngineError.notRunning }
        guard info.protocolVersion == 1 else {
            throw EngineError(code: "protocol", message: "This engine speaks protocol \(info.protocolVersion); the app needs 1.")
        }
        hello = info
        setState(.running(info))
        return info
    }

    /// Final app shutdown. Late scheduler and view requests cannot relaunch a helper.
    public func shutdown() async {
        closed = true
        await stop()
        ready.continuation.finish()
    }

    /// A reusable stop. Concurrent callers wait for the same process to finish.
    public func stop() async {
        if let stopping { return await stopping.value }
        restartTask?.cancel()
        restartTask = nil
        let starting = startTask
        starting?.cancel()
        let task = Task {
            await stopSession()
            _ = await starting?.result
            hello = nil
            setState(.stopped)
            stopping = nil
        }
        stopping = task
        await task.value
    }

    private func stopSession() async {
        guard let session else { return }
        let wasReady = hello != nil
        self.session = nil
        failAll(EngineError.notRunning)
        readerTask?.cancel()
        resumeReader()
        readerTask = nil
        // Before handshake completes, a cold-starting helper has not entered its stdin loop
        // and owns no active transfers; escalate to SIGTERM promptly instead of waiting stopGrace.
        let grace = wasReady ? configuration.stopGrace : min(configuration.stopGrace, 0.25)
        await reap(session, grace: grace)
    }

    // Losing stdout does not imply the worker has exited. Even when shutdown
    // overlaps that loss, finish one teardown before allowing another launch.
    private func reap(_ session: Session, grace: Double) async {
        if let reaping { return await reaping.value }
        let task = Task {
            defer { reaping = nil }
            session.input.close(flags: .stop)
            if await session.waitForExit(timeout: grace) { return }
            if session.process.isRunning { session.process.terminate() }
            if await session.waitForExit(timeout: max(0.5, grace / 3)) { return }
            if session.process.isRunning {
                kill(session.process.processIdentifier, SIGKILL)
                _ = await session.waitForExit(timeout: 2)
            }
        }
        reaping = task
        await task.value
    }

    // MARK: Requests

    /// Publish only a complete queue, even when the bridge needs several messages.
    public func jobSnapshot() async throws -> [Job] {
        struct Page: Decodable, Sendable {
            let jobs: [Job]
            let next: String?
        }
        var jobs: [Job] = []
        var seen = Set<String>()
        var ids = Set<String>()
        var params: JSONValue = ["include_removed": true, "paged": true]
        while true {
            try Task.checkCancellation()
            let page = try await request("jobs.list", params, as: Page.self)
            guard page.jobs.allSatisfy({ !$0.id.isEmpty && ids.insert($0.id).inserted }) else {
                throw EngineError.malformed
            }
            jobs.append(contentsOf: page.jobs)
            guard let cursor = page.next else { return jobs }
            guard !page.jobs.isEmpty, !cursor.isEmpty, seen.insert(cursor).inserted else {
                throw EngineError.malformed
            }
            params = ["include_removed": true, "paged": true, "cursor": .string(cursor)]
        }
    }

    /// Send a request and wait for its result. Starts the engine if needed.
    public func request(_ method: String, _ params: JSONValue = [:], timeout: Double? = nil) async throws -> JSONValue {
        try Task.checkCancellation()
        guard !closed, stopping == nil else { throw EngineError.notRunning }
        if !state.isRunning {
            if case .restarting = state {
                throw EngineError.exited
            }
            try await start()
        }
        return try await send(method, params, timeout: timeout ?? configuration.requestTimeout)
    }

    public func request<T: Decodable & Sendable>(_ method: String, _ params: JSONValue = [:], as type: T.Type, timeout: Double? = nil) async throws -> T {
        do {
            return try await request(method, params, timeout: timeout).decode(T.self)
        } catch let error as DecodingError {
            _ = error
            throw EngineError.malformed
        }
    }

    private func send(_ method: String, _ params: JSONValue, timeout: Double) async throws -> JSONValue {
        guard let session, reaping == nil, !session.hasExited else { throw EngineError.notRunning }
        nextID += 1
        let id = "r\(nextID)"
        let message: JSONValue = ["v": 1, "id": .string(id), "method": .string(method), "params": params]
        var data = try JSONEncoder.bridge.encode(message)
        data.append(0x0A)
        let timeoutTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(timeout))
            if !Task.isCancelled { await self?.fail(id, EngineError.timedOut) }
        }
        // A cancelled caller may leave a JSON line in flight. Let its deadline
        // close a genuinely stalled pipe, but allow a healthy write to finish.
        defer { if !writing.contains(id) { timeoutTask.cancel() } }
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<JSONValue, Error>) in
                guard !Task.isCancelled else { return continuation.resume(throwing: CancellationError()) }
                pending[id] = continuation
                // Never block the actor on a full pipe. The stream preserves
                // JSON line order while timeout and shutdown remain runnable.
                writing.insert(id)
                let bytes = data.withUnsafeBytes { DispatchData(bytes: $0) }
                session.input.write(offset: 0, data: bytes, queue: session.writer) { [weak self] done, _, error in
                    guard done || error != 0 else { return }
                    Task { await self?.writeFinished(id, error: error) }
                }
            }
        } onCancel: {
            Task { await self.cancelWaiter(id) }
        }
    }

    private func cancelWaiter(_ id: String) {
        pending.removeValue(forKey: id)?.resume(throwing: CancellationError())
    }

    private func writeFinished(_ id: String, error: Int32) {
        // A failed write must still be marked in flight when fail() closes
        // the broken session. Older completions have already lost their ID.
        if error == 0 { writing.remove(id) }
        else { fail(id, EngineError.exited) }
    }

    private func fail(_ id: String, _ error: Error) {
        pending.removeValue(forKey: id)?.resume(throwing: error)
        // A timed-out partial line cannot be followed by another JSON request.
        if writing.remove(id) != nil, let session {
            session.input.close(flags: .stop)
            Task { await engineExited(generation: session.generation) }
        }
    }

    private func failAll(_ error: Error) {
        let waiting = pending
        pending = [:]
        writing.removeAll()
        waiting.values.forEach { $0.resume(throwing: error) }
    }

    // MARK: Incoming

    private func receive(_ data: Data, generation: Int) async -> Bool {
        guard generation == session?.generation, !Task.isCancelled else { return false }
        // Only this reader can enqueue data. Pause it here, allowing the kernel
        // pipe to throttle the helper until the UI can consume events again.
        if full { await withCheckedContinuation { waitingReader = $0 } }
        guard generation == session?.generation, !Task.isCancelled else { return false }
        handle(line: data)
        return true
    }

    func handle(line: Data) {
        guard let message = try? JSONDecoder.bridge.decode(JSONValue.self, from: line), message["v"]?.int == 1 else { return }
        if let name = message["event"]?.string {
            publish(.event(EngineEvent(name: name, task: message["task"]?.string, data: message["data"] ?? [:])), bytes: line.count)
            return
        }
        guard let id = message["id"]?.string, let waiter = pending.removeValue(forKey: id) else { return }
        writing.remove(id)
        if message["ok"]?.bool == true {
            waiter.resume(returning: message["result"] ?? .null)
        } else {
            let error = message["error"]
            waiter.resume(throwing: EngineError(code: error?["code"]?.string ?? "failed",
                                                message: error?["message"]?.string ?? "The engine reported an error."))
        }
    }

    private func engineExited(generation gen: Int) async {
        guard gen == generation, let session, session.generation == gen else { return }
        await reap(session, grace: min(2, configuration.stopGrace))
        guard self.session === session else { return }
        self.session = nil
        resumeReader()
        hello = nil
        failAll(EngineError.exited)
        if closed || stopping != nil { return }
        if Date().timeIntervalSince(startedAt) > configuration.stableAfter { crashCount = 0 }
        guard crashCount < configuration.restartDelays.count else {
            setState(.failed("The Import engine keeps stopping. Open Diagnostics in Settings › Advanced, or reinstall the app."))
            return
        }
        let delay = configuration.restartDelays[crashCount]
        crashCount += 1
        setState(.restarting(attempt: crashCount, after: delay))
        restartTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled, let self else { return }
            await self.restartAfterCrash()
        }
    }

    private func restartAfterCrash() async {
        restartTask = nil
        guard !closed, stopping == nil else { return }
        _ = try? await start()
    }

    private func setState(_ new: EngineState) {
        state = new
        publish(.state(new))
    }
}

/// Parse each byte once. After an oversized line, ignore the entire remainder
/// through the newline so that a suffix can never become an independent reply.
final class LineSplitter {
    private var buffer = Data()
    private var discarding = false
    private let limit: Int

    init(limit: Int = 8 * 1024 * 1024) { self.limit = limit }

    func append(_ data: Data) -> [Data] {
        var lines: [Data] = []
        var start = data.startIndex
        while start < data.endIndex {
            let end = data[start...].firstIndex(of: 0x0A) ?? data.endIndex
            if !discarding {
                if end - start > limit - buffer.count {
                    discarding = true
                    buffer = Data()
                } else {
                    buffer.append(data[start..<end])
                }
            }
            guard end != data.endIndex else { break }
            if !buffer.isEmpty { lines.append(buffer) }
            buffer = Data()
            discarding = false
            start = end + 1
        }
        return lines
    }
}
