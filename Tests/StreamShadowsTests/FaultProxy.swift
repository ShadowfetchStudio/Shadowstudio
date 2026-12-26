import Foundation
import XCTest
import Darwin

/// A loopback TCP proxy that injects network faults between a publisher and a
/// local receiver. Every fault is local: nothing leaves 127.0.0.1.
final class FaultProxy: @unchecked Sendable {
    enum Mode: Equatable, Sendable {
        /// Forward everything.
        case pass
        /// Forward publisher bytes at most this fast; the TCP window fills behind it.
        case throttle(bytesPerSecond: Int)
        /// Keep sockets open and stop reading both ways, like a link that goes silent.
        case stall
        /// Accept new connections and reset them at once, like a refused port.
        case refuse
    }

    private let lock = NSLock()
    private let workers = DispatchGroup()
    private let listener: Int32
    private let target: UInt16
    private var mode: Mode = .pass // lock
    private var ownership = FaultProxyOwnership() // lock
    private var closed = false // lock
    private(set) var port: UInt16 = 0
    private var counters = (accepted: 0, resets: 0, forwarded: 0) // lock
    // Count actual blocked pumps and refused connections, independently of the instructions sent.
    private var applied = (throttled: 0, stalled: 0, refused: 0) // lock
    var faults: (throttled: Int, stalled: Int, refused: Int) { lock.withLock { applied } }

    /// Bytes the proxy accepts before the publisher must wait, inherited by accepted sockets.
    static let receiveWindow = 64 * 1024

    init(forwardingTo target: UInt16) throws {
        self.target = target
        listener = socket(AF_INET, SOCK_STREAM, 0)
        guard listener >= 0 else { throw POSIXError(.EMFILE) }
        guard Self.nonblocking(listener) else {
            let code = POSIXErrorCode(rawValue: errno) ?? .EIO
            Darwin.close(listener)
            throw POSIXError(code)
        }
        var yes: Int32 = 1
        setsockopt(listener, SOL_SOCKET, SO_REUSEADDR, &yes, socklen_t(MemoryLayout<Int32>.size))
        // Loopback otherwise auto-tunes the receive window to megabytes, which hides a stall or a
        // slow link from the publisher. A real path keeps unacknowledged bytes in the sender's queue.
        var window = Int32(Self.receiveWindow)
        setsockopt(listener, SOL_SOCKET, SO_RCVBUF, &window, socklen_t(MemoryLayout<Int32>.size))
        var address = Self.loopback(port: 0)
        var size = socklen_t(MemoryLayout<sockaddr_in>.size)
        let bound = withUnsafeMutablePointer(to: &address) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                Darwin.bind(listener, $0, size) == 0 && listen(listener, 16) == 0 && getsockname(listener, $0, &size) == 0
            }
        }
        guard bound else { Darwin.close(listener); throw POSIXError(.EADDRINUSE) }
        port = UInt16(bigEndian: address.sin_port)
        launchWorker { [self] in acceptLoop() }
    }

    var stats: (accepted: Int, resets: Int, forwarded: Int) { lock.withLock { counters } }

    func set(_ next: Mode) { lock.withLock { mode = next } }

    /// Retire both directions together. The last worker issues the RST once
    /// neither direction can use the old descriptors, including a pump in poll.
    func resetAll() {
        lock.withLock { counters.resets += ownership.reset().count }
    }

    func stop() {
        lock.withLock {
            guard !closed else { return }
            closed = true
            _ = ownership.reset()
        }
        if workers.wait(timeout: .now() + 4) == .timedOut {
            XCTFail("Loopback proxy workers did not exit within the teardown budget")
        }
    }

    private static func loopback(port: UInt16) -> sockaddr_in {
        var address = sockaddr_in()
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        address.sin_family = sa_family_t(AF_INET)
        address.sin_port = port.bigEndian
        address.sin_addr.s_addr = inet_addr("127.0.0.1")
        return address
    }

    private static func abort(_ fd: Int32) {
        var linger = Darwin.linger(l_onoff: 1, l_linger: 0)
        setsockopt(fd, SOL_SOCKET, SO_LINGER, &linger, socklen_t(MemoryLayout<Darwin.linger>.size))
        Darwin.close(fd)
    }

    private func launchWorker(_ task: @escaping @Sendable () -> Void) {
        let group = workers
        group.enter()
        Thread.detachNewThread {
            defer { group.leave() }
            task()
        }
    }

    private static func nonblocking(_ fd: Int32) -> Bool {
        let flags = fcntl(fd, F_GETFL)
        return flags >= 0 && fcntl(fd, F_SETFL, flags | O_NONBLOCK) == 0
    }

    private static func prepare(_ fd: Int32) -> Bool {
        var yes: Int32 = 1
        return nonblocking(fd) && setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &yes,
                                             socklen_t(MemoryLayout<Int32>.size)) == 0
    }

    private static func transient(_ code: Int32) -> Bool {
        code == EAGAIN || code == EWOULDBLOCK || code == EINTR
    }

    /// Every wait is bounded. The owning worker keeps the descriptor open through poll.
    private static func ready(_ fd: Int32, for events: Int16) -> Int32 {
        var item = pollfd(fd: fd, events: events, revents: 0)
        let result = poll(&item, 1, 100)
        return result < 0 && errno == EINTR ? 0 : result
    }

    private func acceptLoop() {
        // Nobody else closes the listener, even on repeated stops or a failed accept.
        defer { Darwin.close(listener) }
        while !lock.withLock({ closed }) {
            let ready = Self.ready(listener, for: Int16(POLLIN))
            if ready < 0 { return }
            if ready == 0 { continue }
            let accepted = lock.withLock { () -> (fd: Int32, retry: Bool, ticket: UInt64?) in
                guard !closed else { return (-1, false, nil) }
                let client = Darwin.accept(listener, nil, nil)
                guard client >= 0 else { return (-1, Self.transient(errno), nil) }
                counters.accepted += 1
                if mode == .refuse {
                    counters.resets += 1
                    applied.refused += 1
                    return (client, false, nil)
                }
                return (client, false, ownership.epoch)
            }
            if accepted.retry { continue }
            let client = accepted.fd
            guard client >= 0 else { return }
            guard let ticket = accepted.ticket, Self.prepare(client) else {
                Self.abort(client)
                continue
            }
            launchWorker { [self] in connect(client, ticket: ticket) }
        }
    }

    /// Called only with the proxy lock held.
    private func accepts(_ ticket: UInt64) -> Bool {
        !closed && mode != .refuse && ticket == ownership.epoch
    }

    /// A receiver can restart between connections. Bound even a pending connect and
    /// never register a TCP handshake begun before a reset as its replacement.
    private func upstream(for ticket: UInt64) -> Int32? {
        let clock = ProcessInfo.processInfo
        let deadline = clock.systemUptime + 3
        while clock.systemUptime < deadline && lock.withLock({ accepts(ticket) }) {
            let fd = socket(AF_INET, SOCK_STREAM, 0)
            guard fd >= 0 else { return nil }
            guard Self.prepare(fd) else { Darwin.close(fd); return nil }
            var address = Self.loopback(port: target)
            let status = lock.withLock { () -> Int32 in
                guard accepts(ticket) else { return ECANCELED }
                return withUnsafePointer(to: &address) { pointer in
                    pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                        Darwin.connect(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) == 0 ? 0 : errno
                    }
                }
            }
            if status == 0 { return fd }
            if status == EINPROGRESS {
                while clock.systemUptime < deadline && lock.withLock({ accepts(ticket) }) {
                    let ready = Self.ready(fd, for: Int16(POLLOUT))
                    if ready == 0 { continue }
                    var error: Int32 = 0
                    var length = socklen_t(MemoryLayout<Int32>.size)
                    if ready > 0 && getsockopt(fd, SOL_SOCKET, SO_ERROR, &error, &length) == 0 && error == 0 {
                        return fd
                    }
                    break
                }
            }
            Darwin.close(fd)
            guard lock.withLock({ accepts(ticket) }) else { return nil }
            Thread.sleep(forTimeInterval: 0.05)
        }
        return nil
    }

    private func connect(_ client: Int32, ticket: UInt64) {
        guard let server = upstream(for: ticket) else { Self.abort(client); return }
        let pair = lock.withLock { () -> FaultProxyOwnership.Pair? in
            guard accepts(ticket) else { return nil }
            return ownership.register(client: client, upstream: server, ticket: ticket)
        }
        guard let pair else { Self.abort(client); Self.abort(server); return }
        launchWorker { [self] in pump(pair, publishing: false) }
        pump(pair, publishing: true)
    }

    private func pump(_ pair: FaultProxyOwnership.Pair, publishing: Bool) {
        let input = publishing ? pair.client : pair.upstream
        let output = publishing ? pair.upstream : pair.client
        var buffer = [UInt8](repeating: 0, count: 16384)
        let clock = ProcessInfo.processInfo
        var windowStart = clock.systemUptime, windowBytes = 0
        defer {
            let end = lock.withLock { ownership.finish(pair, publishing: publishing) }
            switch end {
            case .reset:
                Self.abort(pair.client)
                Self.abort(pair.upstream)
            case .eof:
                shutdown(pair.client, SHUT_RDWR)
                shutdown(pair.upstream, SHUT_RDWR)
                Darwin.close(pair.client)
                Darwin.close(pair.upstream)
            case nil:
                break
            }
        }
        // Poll outside the lock. Check ownership again inside the same critical
        // section as each nonblocking read and write, including every short write.
        func operating() -> Bool { !closed && ownership.active(pair, publishing: publishing) }
        while let current = lock.withLock({ operating() ? mode : nil }) {
            if current == .stall {
                if publishing { lock.withLock { if operating() { applied.stalled += 1 } } }
                Thread.sleep(forTimeInterval: 0.05)
                continue
            }
            var limit = buffer.count
            if publishing, case .throttle(let rate) = current {
                let now = clock.systemUptime
                if now - windowStart >= 1 { windowStart = now; windowBytes = 0 }
                let allowed = rate - windowBytes
                guard allowed > 0 else {
                    lock.withLock { if operating() { applied.throttled += 1 } }
                    Thread.sleep(forTimeInterval: 0.02)
                    continue
                }
                limit = min(limit, allowed)
            }
            let ready = Self.ready(input, for: Int16(POLLIN))
            if ready < 0 { return }
            if ready == 0 { continue }
            let incoming = lock.withLock { () -> (count: Int, error: Int32) in
                guard operating() else { return (0, 0) }
                guard mode != .stall else { return (-1, EAGAIN) }
                let count = Darwin.read(input, &buffer, limit)
                return (count, count < 0 ? errno : 0)
            }
            if incoming.count < 0 && Self.transient(incoming.error) { continue }
            guard incoming.count > 0 else { return }
            var sent = 0
            while sent < incoming.count {
                let transfer = lock.withLock { () -> (count: Int, error: Int32) in
                    guard operating() else { return (0, 0) }
                    let count = buffer.withUnsafeBytes {
                        Darwin.write(output, $0.baseAddress! + sent, incoming.count - sent)
                    }
                    if count > 0 && publishing { counters.forwarded += count }
                    return (count, count < 0 ? errno : 0)
                }
                if transfer.count < 0 && Self.transient(transfer.error) {
                    guard Self.ready(output, for: Int16(POLLOUT)) >= 0 else { return }
                    continue
                }
                guard transfer.count > 0 else { return }
                sent += transfer.count
            }
            windowBytes += incoming.count
        }
    }
}

/// A local RTMP receiver that accepts one publisher per FFmpeg process, so it
/// restarts after each disconnect and writes each connection to its own segment.
final class RestartingReceiver: @unchecked Sendable {
    private let lock = NSLock()
    private let ffmpeg: String
    private let url: String
    private let folder: URL
    private let isolateStorage: Bool
    private var captures: [ReceiverCapture] = [] // lock
    private var process: Process? // lock
    private var stopped = false // lock
    private(set) var segments: [URL] = [] // lock

    init(ffmpeg: String, url: String, folder: URL, isolateStorage: Bool = false) {
        self.ffmpeg = ffmpeg
        self.url = url
        self.folder = folder
        self.isolateStorage = isolateStorage
    }

    var files: [URL] { lock.withLock { segments } }
    var progress: ReceiverCapture.Sample? { lock.withLock { captures.last }?.progress }

    func finishCaptures() -> [ReceiverCapture.Sample] {
        let sinks = lock.withLock { captures }
        return sinks.map { $0.finish() }
    }

    func start() throws { try launch() }

    private func launch() throws {
        // Start under the lock so stop() either sees this process running or prevents the launch.
        try lock.withLock {
            guard !stopped else { return }
            let file = folder.appendingPathComponent(String(format: "segment-%04d.flv", segments.count))
            segments.append(file)
            let process = Process()
            process.executableURL = URL(fileURLWithPath: ffmpeg)
            let capture = isolateStorage ? try ReceiverCapture(file: file) : nil
            if let capture { process.standardOutput = capture.pipe }
            process.arguments = ["-nostdin", "-loglevel", "warning", "-rw_timeout", "20000000", "-listen", "1",
                                 "-f", "data", "-raw_packet_size", "1024", "-i", url,
                                 "-map", "0:0", "-c", "copy", "-f", "data", "-flush_packets", "1",
                                 capture == nil ? file.path : "pipe:1"]
            FileManager.default.createFile(atPath: file.path + ".log", contents: nil)
            process.standardError = try FileHandle(forWritingTo: URL(fileURLWithPath: file.path + ".log"))
            process.terminationHandler = { [weak self] _ in
                guard let self, !self.lock.withLock({ self.stopped }) else { return }
                try? self.launch()
            }
            try process.run()
            if let capture {
                captures.append(capture)
                capture.start()
            }
            self.process = process
        }
    }

    func stop() {
        let running = lock.withLock { () -> Process? in
            stopped = true
            return process
        }
        if let running, running.isRunning {
            running.terminate()
            DispatchQueue.global().asyncAfter(deadline: .now() + 3) {
                if running.isRunning { kill(running.processIdentifier, SIGKILL) }
            }
            running.waitUntilExit()
        }
    }
}

/// Child processes of this test runner, read through the kernel.
enum ChildProcesses {
    struct Usage {
        var rssMiB = 0.0, footprintMiB = 0.0, cpuSeconds = 0.0
    }

    private static let ticksToSeconds: Double = {
        var base = mach_timebase_info_data_t()
        mach_timebase_info(&base)
        return Double(base.numer) / Double(base.denom) / 1e9
    }()

    static func usage(of pid: pid_t) -> Usage? {
        var info = rusage_info_v4()
        let ok = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
                proc_pid_rusage(pid, RUSAGE_INFO_V4, $0) == 0
            }
        }
        guard ok else { return nil }
        let mib = 1024.0 * 1024.0
        return Usage(rssMiB: Double(info.ri_resident_size) / mib, footprintMiB: Double(info.ri_phys_footprint) / mib,
                     cpuSeconds: Double(info.ri_user_time + info.ri_system_time) * ticksToSeconds)
    }

    static func ids() -> [pid_t] {
        var pids = [pid_t](repeating: 0, count: 256)
        let bytes = proc_listchildpids(getpid(), &pids, Int32(pids.count * MemoryLayout<pid_t>.size))
        guard bytes > 0 else { return [] }
        return Array(pids.prefix(Int(bytes)).filter { $0 > 0 })
    }

    /// The exact argv and environment the kernel holds for one of our children, NULs as spaces.
    static func commandLine(of pid: pid_t) -> String? {
        var mib: [Int32] = [CTL_KERN, KERN_PROCARGS2, pid]
        var size = 0
        guard sysctl(&mib, 3, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buffer = [UInt8](repeating: 0, count: size)
        guard sysctl(&mib, 3, &buffer, &size, nil, 0) == 0 else { return nil }
        return String(decoding: buffer.prefix(size).map { $0 == 0 ? 0x20 : $0 }, as: UTF8.self)
    }

    /// Children other than the fixture's own RTMP listeners.
    static func publishers() -> [pid_t] {
        ids().filter { pid in commandLine(of: pid).map { !$0.contains(" -listen 1 ") } ?? false }
    }
}

func freeLoopbackPort() throws -> UInt16 {
    let fd = socket(AF_INET, SOCK_STREAM, 0)
    defer { close(fd) }
    var address = sockaddr_in()
    address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
    address.sin_family = sa_family_t(AF_INET)
    address.sin_addr.s_addr = inet_addr("127.0.0.1")
    var size = socklen_t(MemoryLayout<sockaddr_in>.size)
    let ok = withUnsafeMutablePointer(to: &address) { pointer in
        pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
            Darwin.bind(fd, $0, size) == 0 && getsockname(fd, $0, &size) == 0
        }
    }
    guard ok else { throw POSIXError(.EADDRNOTAVAIL) }
    return UInt16(bigEndian: address.sin_port)
}
