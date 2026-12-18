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

    public static let exited = EngineError(code: "engine_exited", message: "The VideoShadows engine stopped unexpectedly. It is restarting; try again in a moment.")
    public static let notRunning = EngineError(code: "not_running", message: "The VideoShadows engine is not running.")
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

private enum Incoming: Sendable {
    case line(Data)
    case eof(generation: Int)
}

/// Talks to the Python engine over the JSON-lines bridge and keeps it alive.
///
/// - Starts the engine on demand (`start()` or the first `request`).
/// - Restarts it with backoff when it crashes; pending requests fail with `EngineError.exited`.
/// - `stop()` closes stdin (the engine cancels its tasks and exits), then escalates to SIGTERM and SIGKILL.
///   If the app itself dies, the engine sees stdin close and exits, and its workers watch their parent pid,
///   so no process outlives the app.
public actor EngineClient {
    public nonisolated let messages: AsyncStream<EngineMessage>
    private let continuation: AsyncStream<EngineMessage>.Continuation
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
        (messages, continuation) = AsyncStream.makeStream(of: EngineMessage.self, bufferingPolicy: .bufferingNewest(4096))
        signal(SIGPIPE, SIG_IGN)
    }

    deinit {
        continuation.finish()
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
                if stopping == nil, restartTask == nil {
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

        let (lines, feed) = AsyncStream.makeStream(of: Incoming.self, bufferingPolicy: .unbounded)
        let splitter = LineSplitter()
        output.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if data.isEmpty {
                handle.readabilityHandler = nil
                feed.yield(.eof(generation: gen))
                feed.finish()
            } else {
                for line in splitter.append(data) { feed.yield(.line(line)) }
            }
        }
        let session = Session(process: process, stdin: input.fileHandleForWriting, generation: gen)
        process.terminationHandler = { [weak session] _ in session?.markExited() }
        do {
            try process.run()
        } catch {
            output.fileHandleForReading.readabilityHandler = nil
            feed.finish()
            throw EngineError(code: "launch_failed", message: "The VideoShadows engine could not start: \(error.localizedDescription)")
        }
        try? output.fileHandleForWriting.close()
        try? input.fileHandleForReading.close()
        self.session = session
        startedAt = Date()
        readerTask = Task { [weak self] in
            for await item in lines {
                guard let self else { return }
                await self.receive(item, generation: gen)
            }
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
        continuation.finish()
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
        self.session = nil
        failAll(EngineError.notRunning)
        readerTask?.cancel()
        readerTask = nil
        await reap(session, grace: configuration.stopGrace)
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
        defer { timeoutTask.cancel() }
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
            Task { await self.fail(id, CancellationError()) }
        }
    }

    private func writeFinished(_ id: String, error: Int32) {
        guard writing.remove(id) != nil else { return }
        if error != 0 { fail(id, EngineError.exited) }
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

    private func receive(_ item: Incoming, generation: Int) async {
        guard generation == session?.generation else { return }
        switch item {
        case .line(let data):
            handle(line: data)
        case .eof(let gen):
            await engineExited(generation: gen)
        }
    }

    func handle(line: Data) {
        guard let message = try? JSONDecoder.bridge.decode(JSONValue.self, from: line), message["v"]?.int == 1 else { return }
        if let name = message["event"]?.string {
            continuation.yield(.event(EngineEvent(name: name, task: message["task"]?.string, data: message["data"] ?? [:])))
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
        hello = nil
        failAll(EngineError.exited)
        if closed || stopping != nil { return }
        if Date().timeIntervalSince(startedAt) > configuration.stableAfter { crashCount = 0 }
        guard crashCount < configuration.restartDelays.count else {
            setState(.failed("The VideoShadows engine keeps stopping. Open Diagnostics in Settings › Advanced, or reinstall the app."))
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
        continuation.yield(.state(new))
    }

    /// Test hook: kill the engine abruptly to exercise crash recovery.
    public func simulateCrash() {
        guard let session, session.process.isRunning else { return }
        kill(session.process.processIdentifier, SIGKILL)
    }
}

/// Splits a byte stream into newline-terminated lines (called serially from the pipe's readability handler).
final class LineSplitter: @unchecked Sendable {
    private var buffer = Data()
    private let limit: Int

    init(limit: Int = 8 * 1024 * 1024) { self.limit = limit }

    func append(_ data: Data) -> [Data] {
        buffer.append(data)
        var lines: [Data] = []
        while let index = buffer.firstIndex(of: 0x0A) {
            let line = buffer[buffer.startIndex..<index]
            if !line.isEmpty { lines.append(Data(line)) }
            buffer.removeSubrange(buffer.startIndex...index)
        }
        if buffer.count > limit { buffer.removeAll() }  // drop an oversized partial line rather than grow forever
        return lines
    }
}
