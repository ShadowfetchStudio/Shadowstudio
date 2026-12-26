import CryptoKit
import Darwin
import Synchronization
import Foundation
import StudioKit
import StudioTestSupport
import XCTest

final class FFmpegInstallerTests: XCTestCase {
    private var scratchDir: URL!

    override func setUpWithError() throws {
        scratchDir = StudioTestSpace.root
            .appending(path: "FFmpegInstallerTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: scratchDir, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        if let scratchDir {
            try? FileManager.default.removeItem(at: scratchDir)
        }
    }

    // MARK: - Loopback HTTP Test Server

    private final class LoopbackHTTPServer: @unchecked Sendable {
        let port: UInt16
        private let listenFD: Int32
        private let queue = DispatchQueue(label: "test.loopback.http")
        private let didStop = Mutex(false)
        private var stopped: Bool { didStop.withLock { $0 } }

        init(payload: Data, statusLine: String = "HTTP/1.1 200 OK", chunkDelayMicroseconds: useconds_t = 0) throws {
            let fd = socket(AF_INET, SOCK_STREAM, 0)
            guard fd >= 0 else { throw POSIXError(.EIO) }
            var yes: Int32 = 1
            setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &yes, socklen_t(MemoryLayout<Int32>.size))

            var addr = sockaddr_in()
            addr.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
            addr.sin_family = sa_family_t(AF_INET)
            addr.sin_port = 0
            addr.sin_addr = in_addr(s_addr: inet_addr("127.0.0.1"))

            let bindResult = withUnsafePointer(to: &addr) {
                $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                    Darwin.bind(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
                }
            }
            guard bindResult == 0, listen(fd, 8) == 0 else {
                close(fd)
                throw POSIXError(.EADDRINUSE)
            }

            var bound = sockaddr_in()
            var len = socklen_t(MemoryLayout<sockaddr_in>.size)
            _ = withUnsafeMutablePointer(to: &bound) {
                $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                    getsockname(fd, $0, &len)
                }
            }
            self.port = UInt16(bigEndian: bound.sin_port)
            self.listenFD = fd

            queue.async { [weak self] in
                while let self, !self.stopped {
                    let client = accept(fd, nil, nil)
                    guard client >= 0 else { break }
                    var noPipe: Int32 = 1
                    setsockopt(client, SOL_SOCKET, SO_NOSIGPIPE, &noPipe, socklen_t(MemoryLayout<Int32>.size))
                    var reqBuf = [UInt8](repeating: 0, count: 4096)
                    _ = recv(client, &reqBuf, reqBuf.count, 0)

                    let header = "\(statusLine)\r\nContent-Length: \(payload.count)\r\nConnection: close\r\n\r\n"
                    let headerData = Data(header.utf8)
                    headerData.withUnsafeBytes { ptr in
                        if let base = ptr.baseAddress {
                            _ = send(client, base, headerData.count, 0)
                        }
                    }

                    if chunkDelayMicroseconds > 0 {
                        let chunkSize = 4096
                        var offset = 0
                        while offset < payload.count && !self.stopped {
                            let end = min(offset + chunkSize, payload.count)
                            let slice = payload[offset..<end]
                            let sent = slice.withUnsafeBytes { ptr -> Int in
                                guard let base = ptr.baseAddress else { return -1 }
                                return send(client, base, slice.count, 0)
                            }
                            if sent <= 0 { break }
                            offset = end
                            usleep(chunkDelayMicroseconds)
                        }
                    } else {
                        payload.withUnsafeBytes { ptr in
                            if let base = ptr.baseAddress {
                                _ = send(client, base, payload.count, 0)
                            }
                        }
                    }
                    close(client)
                }
            }
        }

        func stop() {
            guard didStop.withLock({ stopped in
                guard !stopped else { return false }
                stopped = true
                return true
            }) else { return }
            shutdown(listenFD, SHUT_RDWR)
            let descriptor = listenFD
            queue.async { close(descriptor) }
        }

        deinit {
            stop()
        }
    }

    private func sha256Hex(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    // MARK: - Tests

    func testOversizedTransferPreservesExistingToolAndStopIsIdempotent() async throws {
        let payload = Data(repeating: 65, count: 4096)
        let server = try LoopbackHTTPServer(payload: payload)
        defer { server.stop(); server.stop() }
        let target = scratchDir.appending(path: "ffmpeg")
        let prior = Data("prior".utf8)
        try prior.write(to: target)
        let spec = FFmpegDownloadSpec(url: URL(string: "http://127.0.0.1:\(server.port)/ffmpeg")!,
                                      expectedSHA256: sha256Hex(payload))
        do {
            _ = try await FFmpegInstaller.install(spec: spec, destinationDirectory: scratchDir, maximumBytes: 4095)
            XCTFail("Expected a size error")
        } catch FFmpegInstallError.invalidBinary(let message) {
            XCTAssertTrue(message.contains("size"))
        }
        XCTAssertEqual(try Data(contentsOf: target), prior)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: scratchDir.path), ["ffmpeg"])
    }

    func testInstallVerifiesSHA256SetsPermissionsAndResolvesManagedPath() async throws {
        let payload = Data("#!/bin/sh\necho ffmpeg-fixture\n".utf8)
        let digest = sha256Hex(payload)
        let server = try LoopbackHTTPServer(payload: payload)
        defer { server.stop() }

        let env = ["STUDIO_TEST_ROOT": scratchDir.path, "PATH": ""]
        let toolsDir = MediaTools.toolsDirectory(environment: env)
        let spec = FFmpegDownloadSpec(
            url: URL(string: "http://127.0.0.1:\(server.port)/ffmpeg")!,
            expectedSHA256: digest
        )

        let installed = try await FFmpegInstaller.install(spec: spec, destinationDirectory: toolsDir)
        XCTAssertEqual(installed.path, toolsDir.appending(path: "ffmpeg").path)
        XCTAssertEqual(try Data(contentsOf: installed), payload)

        var st = stat()
        XCTAssertEqual(stat(installed.path, &st), 0)
        XCTAssertEqual(st.st_mode & 0o777, 0o755)
        XCTAssertEqual(MediaTools.resolveFFmpeg(environment: env), installed.path)
    }

    func testSHA256MismatchRejectsAndCleansUpStaging() async throws {
        let payload = Data("#!/bin/sh\necho tampered\n".utf8)
        let wrongDigest = String(repeating: "0", count: 64)
        let server = try LoopbackHTTPServer(payload: payload)
        defer { server.stop() }

        let toolsDir = scratchDir.appending(path: "tools", directoryHint: .isDirectory)
        let spec = FFmpegDownloadSpec(
            url: URL(string: "http://127.0.0.1:\(server.port)/ffmpeg")!,
            expectedSHA256: wrongDigest
        )

        do {
            _ = try await FFmpegInstaller.install(spec: spec, destinationDirectory: toolsDir)
            XCTFail("Expected sha256Mismatch")
        } catch let error as FFmpegInstallError {
            if case .sha256Mismatch(let expected, let actual) = error {
                XCTAssertEqual(expected, wrongDigest)
                XCTAssertEqual(actual, sha256Hex(payload))
            } else {
                XCTFail("Unexpected error: \(error)")
            }
        }

        let remaining = (try? FileManager.default.contentsOfDirectory(atPath: toolsDir.path)) ?? []
        XCTAssertTrue(remaining.isEmpty, "No staging or target files should remain: \(remaining)")
    }

    func testRejectedInstallNeverDisplaysPrivateURLParts() async throws {
        let cases = [
            "http://trial-user:trial-password@example.invalid/private-part?code=trial-code#trial-fragment",
            "custom:trial-secret?file=private-part",
            "file:///private-part/ffmpeg"
        ]
        for text in cases {
            let spec = FFmpegDownloadSpec(url: try XCTUnwrap(URL(string: text)),
                                          expectedSHA256: String(repeating: "c", count: 64))
            do {
                _ = try await FFmpegInstaller.install(spec: spec, destinationDirectory: scratchDir)
                XCTFail("An untrusted URL reached the transport")
            } catch let error as FFmpegInstallError {
                guard case .insecureURL = error else { return XCTFail("Unexpected error") }
                for description in [error.localizedDescription, FFmpegInstallError.insecureURL(text).localizedDescription] {
                    XCTAssertFalse(description.contains("trial-"), "Private account or authorization material appeared")
                    XCTAssertFalse(description.contains("private-part"), "A private path appeared")
                    XCTAssertTrue(description.contains("HTTPS"))
                }
            }
        }
    }

    func testInsecureNonLoopbackURLIsRefused() async throws {
        let spec = FFmpegDownloadSpec(
            url: URL(string: "http://example.com/ffmpeg")!,
            expectedSHA256: String(repeating: "a", count: 64)
        )
        do {
            _ = try await FFmpegInstaller.install(spec: spec, destinationDirectory: scratchDir)
            XCTFail("Expected insecureURL error")
        } catch let error as FFmpegInstallError {
            XCTAssertEqual(error, .insecureURL("http://example.com/ffmpeg"))
        }
    }

    func testSymlinkTargetAndDirectoryAreRefused() async throws {
        let payload = Data("#!/bin/sh\necho ok\n".utf8)
        let server = try LoopbackHTTPServer(payload: payload)
        defer { server.stop() }
        let spec = FFmpegDownloadSpec(
            url: URL(string: "http://127.0.0.1:\(server.port)/ffmpeg")!,
            expectedSHA256: sha256Hex(payload)
        )

        // 1. Target binary is a symlink
        let dir1 = scratchDir.appending(path: "tools1", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: dir1, withIntermediateDirectories: true)
        let decoy = scratchDir.appending(path: "decoy")
        try Data("decoy".utf8).write(to: decoy)
        let linkTarget = dir1.appending(path: "ffmpeg")
        try FileManager.default.createSymbolicLink(at: linkTarget, withDestinationURL: decoy)

        do {
            _ = try await FFmpegInstaller.install(spec: spec, destinationDirectory: dir1)
            XCTFail("Expected symlinkRefused for target")
        } catch let error as FFmpegInstallError {
            XCTAssertEqual(error, .symlinkRefused(linkTarget.path))
        }

        // 2. Destination directory itself is a symlink
        let realDir = scratchDir.appending(path: "realDir", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: realDir, withIntermediateDirectories: true)
        let linkDir = scratchDir.appending(path: "linkDir")
        try FileManager.default.createSymbolicLink(at: linkDir, withDestinationURL: realDir)

        do {
            _ = try await FFmpegInstaller.install(spec: spec, destinationDirectory: linkDir)
            XCTFail("Expected symlinkRefused for directory")
        } catch let error as FFmpegInstallError {
            XCTAssertEqual(error, .symlinkRefused(linkDir.path))
        }
    }

    func testCancellationStopsDownloadAndCleansUp() async throws {
        let payload = Data(repeating: 0x41, count: 256 * 1024)
        let server = try LoopbackHTTPServer(payload: payload, chunkDelayMicroseconds: 20_000)
        defer { server.stop() }

        let toolsDir = scratchDir.appending(path: "cancel-tools", directoryHint: .isDirectory)
        let spec = FFmpegDownloadSpec(
            url: URL(string: "http://127.0.0.1:\(server.port)/ffmpeg")!,
            expectedSHA256: sha256Hex(payload)
        )

        let task = Task {
            try await FFmpegInstaller.install(spec: spec, destinationDirectory: toolsDir)
        }
        try await Task.sleep(nanoseconds: 40_000_000)
        task.cancel()

        do {
            _ = try await task.value
            XCTFail("Expected cancellation")
        } catch let error as FFmpegInstallError {
            XCTAssertEqual(error, .cancelled)
        } catch is CancellationError {
            // Also acceptable
        }

        let remaining = (try? FileManager.default.contentsOfDirectory(atPath: toolsDir.path)) ?? []
        XCTAssertTrue(remaining.isEmpty, "No staging files should remain after cancellation: \(remaining)")
    }

    // No sockets or real helper binaries. Force the first progress callback at 64 KiB.
    private final class TransferFixture: URLProtocol, @unchecked Sendable {
        override class func canInit(with request: URLRequest) -> Bool { true }
        override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

        override func startLoading() {
            let url = request.url!
            let count = Int(url.lastPathComponent)!
            let headers = url.path.contains("/declared/") ? ["Content-Length": String(count)] : [:]
            let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: headers)!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data(repeating: 65, count: count))
            client?.urlProtocolDidFinishLoading(self)
        }

        override func stopLoading() {}
    }

    private func fixtureSession() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [TransferFixture.self]
        return URLSession(configuration: config)
    }

    private func fixtureSpec(count: Int = 65_537, declared: Bool = true) -> FFmpegDownloadSpec {
        let type = declared ? "declared" : "unknown"
        let url = URL(string: "http://127.0.0.1:1/\(type)/\(count)")!
        return FFmpegDownloadSpec(url: url, expectedSHA256: sha256Hex(Data(repeating: 65, count: count)),
                                  binaryName: "fixture")
    }

    func testTransferBoundaryPreservesThePreviousFileOnOverflow() async throws {
        let session = fixtureSession()
        defer { session.invalidateAndCancel() }
        let target = scratchDir.appending(path: "fixture")
        for declared in [true, false] {
            for size in [65_537, 65_538] {
                let previous = Data("saved before the transfer".utf8)
                try previous.write(to: target)
                do {
                    _ = try await FFmpegInstaller.install(spec: fixtureSpec(count: size, declared: declared),
                                                         destinationDirectory: scratchDir, session: session,
                                                         maximumBytes: 65_537)
                    XCTAssertEqual(size, 65_537)
                    XCTAssertEqual(try Data(contentsOf: target), Data(repeating: 65, count: size))
                } catch FFmpegInstallError.invalidBinary(let reason) {
                    XCTAssertEqual(size, 65_538)
                    XCTAssertTrue(reason.contains("size"))
                    XCTAssertEqual(try Data(contentsOf: target), previous)
                }
                XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: scratchDir.path), ["fixture"])
            }
        }
    }

    func testTransferCancellationAtAFullBlockPreservesThePreviousFile() async throws {
        let session = fixtureSession()
        defer { session.invalidateAndCancel() }
        let folder = try XCTUnwrap(scratchDir)
        let target = folder.appending(path: "fixture")
        let previous = Data("saved before the transfer".utf8)
        try previous.write(to: target)
        let spec = fixtureSpec()
        let task = Task {
            try await FFmpegInstaller.install(spec: spec, destinationDirectory: folder, session: session) { progress in
                if progress < 1 { withUnsafeCurrentTask { $0?.cancel() } }
            }
        }
        do {
            _ = try await task.value
            XCTFail("Canceled download reached its destination")
        } catch let error as FFmpegInstallError {
            XCTAssertEqual(error, .cancelled)
        } catch is CancellationError {}
        XCTAssertEqual(try Data(contentsOf: target), previous)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: folder.path), ["fixture"])
    }

    func testTransferRefusesAChangedDestinationAndKeepsTheCompetingCopy() async throws {
        let session = fixtureSession()
        defer { session.invalidateAndCancel() }
        let target = scratchDir.appending(path: "fixture")
        try Data("original".utf8).write(to: target)
        let newer = Data("saved by another window".utf8)
        do {
            _ = try await FFmpegInstaller.install(spec: fixtureSpec(), destinationDirectory: scratchDir, session: session) { value in
                guard value < 1 else { return }
                do { try newer.write(to: target, options: .atomic) }
                catch { XCTFail("Could not prepare the competing save") }
            }
            XCTFail("A stale download replaced another save")
        } catch FFmpegInstallError.invalidBinary {}
        XCTAssertEqual(try Data(contentsOf: target), newer)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: scratchDir.path), ["fixture"])
    }

    func testTransferKeepsBothFoldersWhenTheDestinationMoves() async throws {
        let session = fixtureSession()
        defer { session.invalidateAndCancel() }
        let folder = scratchDir.appending(path: "initial")
        let moved = scratchDir.appending(path: "renamed")
        let previous = Data("prior".utf8)
        let different = Data("unrelated".utf8)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try previous.write(to: folder.appending(path: "fixture"))
        do {
            _ = try await FFmpegInstaller.install(spec: fixtureSpec(), destinationDirectory: folder, session: session) { value in
                guard value < 1 else { return }
                do {
                    try FileManager.default.moveItem(at: folder, to: moved)
                    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                    try different.write(to: folder.appending(path: "fixture"))
                } catch { XCTFail("Could not prepare the moved folder") }
            }
            XCTFail("The transfer was published in a different folder")
        } catch FFmpegInstallError.invalidBinary {}
        XCTAssertEqual(try Data(contentsOf: moved.appending(path: "fixture")), previous)
        XCTAssertEqual(try Data(contentsOf: folder.appending(path: "fixture")), different)
        for url in [moved, folder] {
            XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: url.path), ["fixture"])
        }
    }

    func testAnInPlaceCompetingSaveWithRestoredTimestampWins() async throws {
        let session = fixtureSession()
        defer { session.invalidateAndCancel() }
        let target = scratchDir.appending(path: "fixture")
        try Data("original".utf8).write(to: target)
        let other = Data("distinct".utf8)
        let changed = Mutex(false)
        do {
            _ = try await FFmpegInstaller.install(spec: fixtureSpec(), destinationDirectory: scratchDir, session: session) { value in
                guard value < 1 else { return }
                let fd = open(target.path, O_WRONLY | O_NOFOLLOW | O_CLOEXEC)
                guard fd >= 0 else { return XCTFail("Could not open the fixture") }
                defer { close(fd) }
                var info = stat()
                guard fstat(fd, &info) == 0 else { return XCTFail("Could not record the old date") }
                let bytes = other.withUnsafeBytes { pwrite(fd, $0.baseAddress!, $0.count, 0) }
                guard bytes == other.count, futimens(fd, [info.st_atimespec, info.st_mtimespec]) == 0 else {
                    return XCTFail("Could not preserve the edit's original timestamp")
                }
                changed.withLock { $0 = true }
            }
            XCTFail("A download replaced a competing edit")
        } catch FFmpegInstallError.invalidBinary {}
        XCTAssertTrue(changed.withLock { $0 })
        XCTAssertEqual(try Data(contentsOf: target), other)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: scratchDir.path), ["fixture"])
    }

    func testInstallationRechecksTheActualBytesAfterStreaming() async throws {
        let session = fixtureSession()
        defer { session.invalidateAndCancel() }
        let folder = try XCTUnwrap(scratchDir)
        let target = folder.appending(path: "fixture")
        let previous = Data("keep this tool".utf8)
        try previous.write(to: target)
        let changed = Mutex(false)
        do {
            _ = try await FFmpegInstaller.install(spec: fixtureSpec(), destinationDirectory: folder, session: session) { value in
                guard value < 1 else { return }
                do {
                    let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
                    let staged = try XCTUnwrap(files.first { $0.lastPathComponent.hasPrefix(".fixture.staging.") })
                    let handle = try FileHandle(forWritingTo: staged)
                    defer { try? handle.close() }
                    try handle.write(contentsOf: Data([0x42]))
                    try handle.synchronize()
                    changed.withLock { $0 = true }
                } catch { XCTFail("Failed to change the staged fixture") }
            }
            XCTFail("Unverified staged bytes replaced the previous tool")
        } catch FFmpegInstallError.sha256Mismatch {}
        XCTAssertTrue(changed.withLock { $0 })
        XCTAssertEqual(try Data(contentsOf: target), previous)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: folder.path), ["fixture"])
    }
}
