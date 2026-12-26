import CryptoKit
import Darwin
import Foundation

/// Shared detection for external media tools (FFmpeg / ffprobe).
/// Shadow Studio ships without bundled GPL FFmpeg/x264/x265 binaries.
public enum MediaTools {
    /// App-managed tools directory (`~/Library/Application Support/Shadow Studio/tools`),
    /// honoring `STUDIO_TEST_ROOT` for isolated test runs.
    public static func toolsDirectory(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser
    ) -> URL {
        if let testRoot = environment["STUDIO_TEST_ROOT"], !testRoot.isEmpty {
            return URL(fileURLWithPath: testRoot, isDirectory: true)
                .appending(path: "tools", directoryHint: .isDirectory)
        }
        return homeDirectory
            .appending(path: "Library/Application Support/Shadow Studio/tools", directoryHint: .isDirectory)
    }

    /// Returns true if `path` resolves to an executable regular file.
    public static func isExecutableFile(_ path: String) -> Bool {
        var info = stat()
        return stat(path, &info) == 0
            && (info.st_mode & S_IFMT) == S_IFREG
            && FileManager.default.isExecutableFile(atPath: path)
    }

    /// Returns true if `path` itself is a symbolic link (without following it).
    public static func isSymlink(_ path: String) -> Bool {
        var info = stat()
        return lstat(path, &info) == 0 && (info.st_mode & S_IFMT) == S_IFLNK
    }

    /// Resolves `ffmpeg` in priority order:
    /// 1. Explicit user custom path (if non-empty, returns it only when executable, else `nil`)
    /// 2. App-managed tools directory (`~/Library/Application Support/Shadow Studio/tools/ffmpeg`, symlinks refused)
    /// 3. Standard Homebrew & user locations (`/opt/homebrew/bin/ffmpeg`, `/usr/local/bin/ffmpeg`, `~/.local/bin/ffmpeg`, `/usr/bin/ffmpeg`)
    /// 4. `PATH` environment variable
    public static func resolveFFmpeg(
        customPath: String = "",
        environment: [String: String] = ProcessInfo.processInfo.environment,
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser
    ) -> String? {
        let trimmedCustom = customPath.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedCustom.isEmpty {
            return isExecutableFile(trimmedCustom) ? trimmedCustom : nil
        }

        let managed = toolsDirectory(environment: environment, homeDirectory: homeDirectory)
            .appending(path: "ffmpeg").path
        if !isSymlink(managed) && isExecutableFile(managed) {
            return managed
        }

        let home = homeDirectory.path
        let candidates = [
            "\(home)/.local/bin/ffmpeg",
            "/opt/homebrew/bin/ffmpeg",
            "/usr/local/bin/ffmpeg",
            "/usr/bin/ffmpeg"
        ]
        for path in candidates where isExecutableFile(path) {
            return path
        }

        if let envPath = environment["PATH"] {
            for dir in envPath.split(separator: ":") {
                let candidate = "\(dir)/ffmpeg"
                if isExecutableFile(candidate) {
                    return candidate
                }
            }
        }
        return nil
    }
}

public enum FFmpegInstallError: Error, LocalizedError, Equatable, Sendable {
    case insecureURL(String)
    case httpError(Int)
    case sha256Mismatch(expected: String, actual: String)
    case symlinkRefused(String)
    case invalidBinary(String)
    case cancelled

    public var errorDescription: String? {
        switch self {
        case .insecureURL:
            // A rejected link may contain a password, signed query or private local path.
            return "Couldn’t download FFmpeg. Choose an HTTPS link."
        case .httpError(let status):
            return "FFmpeg download failed with HTTP status \(status)."
        case .sha256Mismatch(let expected, let actual):
            return "FFmpeg SHA-256 verification failed (expected \(expected.prefix(12))…, got \(actual.prefix(12))…)."
        case .symlinkRefused(let path):
            return "Refused to install into symbolic link: \(path)"
        case .invalidBinary(let reason):
            return "Downloaded FFmpeg binary is invalid: \(reason)"
        case .cancelled:
            return "FFmpeg installation was cancelled."
        }
    }
}

public struct FFmpegDownloadSpec: Sendable, Equatable {
    public var url: URL
    public var expectedSHA256: String
    public var binaryName: String

    public init(url: URL, expectedSHA256: String, binaryName: String = "ffmpeg") {
        self.url = url
        self.expectedSHA256 = expectedSHA256.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        self.binaryName = binaryName
    }
}

/// On-demand FFmpeg installer with HTTPS enforcement, SHA-256 verification,
/// symlink refusal, progress reporting, cancellation, and atomic `0o755` install.
public enum FFmpegInstaller {
    /// The bytes received over the network may differ from the file that would be installed.
    /// Check the open file itself and keep its version across verification and publication.
    private static func verifyStagedFile(_ handle: FileHandle, expected: String) throws {
        try handle.seek(toOffset: 0)
        var hash = SHA256()
        while let block = try handle.read(upToCount: 256 * 1024), !block.isEmpty {
            if Task.isCancelled { throw FFmpegInstallError.cancelled }
            hash.update(data: block)
        }
        let digest = hash.finalize().map { String(format: "%02x", $0) }.joined()
        guard digest == expected else {
            throw FFmpegInstallError.sha256Mismatch(expected: expected, actual: digest)
        }
    }

    /// Returns true if `url` uses HTTPS, or loopback HTTP (`127.0.0.1`, `localhost`, `::1`) for local tests.
    public static func isAllowedDownloadURL(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased() else { return false }
        if scheme == "https" {
            return url.host?.isEmpty == false
        }
        if scheme == "http", let host = url.host?.lowercased() {
            return host == "127.0.0.1" || host == "localhost" || host == "::1"
        }
        return false
    }

    /// Downloads, verifies (SHA-256), stages, and atomically installs `spec.binaryName` into `destinationDirectory`.
    @discardableResult
    public static func install(
        spec: FFmpegDownloadSpec,
        destinationDirectory: URL = MediaTools.toolsDirectory(),
        session: URLSession = .shared,
        maximumBytes: Int64 = 512 * 1024 * 1024,
        progress: (@Sendable (Double) -> Void)? = nil
    ) async throws -> URL {
        guard isAllowedDownloadURL(spec.url) else {
            throw FFmpegInstallError.insecureURL(spec.url.absoluteString)
        }
        guard spec.expectedSHA256.count == 64,
              spec.expectedSHA256.allSatisfy({ $0.isHexDigit }) else {
            throw FFmpegInstallError.invalidBinary("Expected SHA-256 digest must be 64 hex characters.")
        }
        guard !spec.binaryName.isEmpty,
              !spec.binaryName.contains("/"), !spec.binaryName.utf8.contains(0),
              spec.binaryName != ".",
              spec.binaryName != ".." else {
            throw FFmpegInstallError.invalidBinary("Invalid binary name.")
        }

        try Task.checkCancellation()

        // Refuse symlinks on the destination directory and target path.
        if MediaTools.isSymlink(destinationDirectory.path) {
            throw FFmpegInstallError.symlinkRefused(destinationDirectory.path)
        }
        try FileManager.default.createDirectory(at: destinationDirectory, withIntermediateDirectories: true)
        if MediaTools.isSymlink(destinationDirectory.path) {
            throw FFmpegInstallError.symlinkRefused(destinationDirectory.path)
        }

        let targetURL = destinationDirectory.appending(path: spec.binaryName)
        if MediaTools.isSymlink(targetURL.path) {
            throw FFmpegInstallError.symlinkRefused(targetURL.path)
        }

        // Keep cleanup and publication attached to the same folder even if it is moved.
        let directory = open(destinationDirectory.path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
        guard directory >= 0 else { throw FFmpegInstallError.invalidBinary("Could not open the tools folder.") }
        defer { close(directory) }
        let destination = try SaveDirectory(containing: targetURL)
        let original: SaveVersion?
        do { original = try SaveVersion(at: targetURL, directory: directory) }
        catch { throw FFmpegInstallError.invalidBinary("Could not verify the existing tool.") }
        let stagingName = ".\(spec.binaryName).staging.\(UUID().uuidString)"

        let request = URLRequest(url: spec.url, cachePolicy: .reloadIgnoringLocalCacheData)
        let bytes: URLSession.AsyncBytes
        let response: URLResponse
        do {
            (bytes, response) = try await session.bytes(for: request)
        } catch is CancellationError {
            throw FFmpegInstallError.cancelled
        } catch let error as URLError where error.code == .cancelled {
            throw FFmpegInstallError.cancelled
        }

        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw FFmpegInstallError.httpError(http.statusCode)
        }

        let expectedLength = response.expectedContentLength
        let tooLarge = FFmpegInstallError.invalidBinary("The download exceeds the allowed size.")
        guard maximumBytes > 0, expectedLength <= maximumBytes else { throw tooLarge }
        let descriptor = openat(directory, stagingName, O_CREAT | O_EXCL | O_RDWR | O_CLOEXEC | O_NOFOLLOW, 0o600)
        guard descriptor >= 0 else { throw FFmpegInstallError.invalidBinary("Could not create the temporary download.") }
        var published = false
        let handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        func ownsStage() -> Bool {
            var entry = stat(), opened = stat()
            return fstatat(directory, stagingName, &entry, AT_SYMLINK_NOFOLLOW) == 0 && fstat(descriptor, &opened) == 0
                && entry.st_dev == opened.st_dev && entry.st_ino == opened.st_ino && opened.st_nlink == 1
        }
        defer {
            if !published && ownsStage() { _ = unlinkat(directory, stagingName, 0) }
            try? handle.close()
        }
        var hasher = SHA256()
        var totalWritten: Int64 = 0
        var buffer = Data()
        buffer.reserveCapacity(65536)

        do {
            for try await byte in bytes {
                if Task.isCancelled {
                    throw FFmpegInstallError.cancelled
                }
                guard totalWritten < maximumBytes - Int64(buffer.count) else { throw tooLarge }
                buffer.append(byte)
                if buffer.count >= 65536 {
                    try handle.write(contentsOf: buffer)
                    hasher.update(data: buffer)
                    totalWritten += Int64(buffer.count)
                    buffer.removeAll(keepingCapacity: true)
                    if expectedLength > 0 {
                        progress?(min(0.99, Double(totalWritten) / Double(expectedLength)))
                    }
                }
            }
            if !buffer.isEmpty {
                try handle.write(contentsOf: buffer)
                hasher.update(data: buffer)
                totalWritten += Int64(buffer.count)
                buffer.removeAll(keepingCapacity: false)
            }
            try Task.checkCancellation()
            try handle.synchronize()
        } catch is CancellationError {
            throw FFmpegInstallError.cancelled
        } catch let error as URLError where error.code == .cancelled {
            throw FFmpegInstallError.cancelled
        }

        guard totalWritten > 0 else {
            throw FFmpegInstallError.invalidBinary("Downloaded file is empty.")
        }

        let actualDigest = hasher.finalize().map { String(format: "%02x", $0) }.joined()
        guard actualDigest == spec.expectedSHA256 else {
            throw FFmpegInstallError.sha256Mismatch(expected: spec.expectedSHA256, actual: actualDigest)
        }

        let stage = destinationDirectory.appending(path: stagingName)
        let changed = FFmpegInstallError.invalidBinary("The tools folder or download changed. Please try again.")
        guard ownsStage(), let version = try SaveVersion(at: stage, directory: directory),
              version.size == totalWritten else { throw changed }
        try verifyStagedFile(handle, expected: spec.expectedSHA256)

        var folder = stat(), current = stat()
        guard fstat(directory, &folder) == 0, lstat(destinationDirectory.path, &current) == 0,
              folder.st_dev == current.st_dev, folder.st_ino == current.st_ino, ownsStage(),
              try SaveVersion(at: stage, directory: directory) == version else { throw changed }
        if MediaTools.isSymlink(targetURL.path) {
            throw FFmpegInstallError.symlinkRefused(targetURL.path)
        }
        guard try SaveVersion(at: targetURL, directory: directory) == original else {
            throw FFmpegInstallError.invalidBinary("Another copy changed the destination. Check the tool and try again.")
        }
        guard fchmod(descriptor, 0o755) == 0 else {
            throw FFmpegInstallError.invalidBinary("Could not set executable permissions (errno \(errno)).")
        }
        // chmod changes ctime. Check the identity again and use the shared save exchange
        // to preserve an unexpected file even if it arrives after the preflight check.
        guard ownsStage(), let executable = try SaveVersion(at: stage, directory: directory),
              executable.isSameFile(as: version) else { throw changed }
        if Task.isCancelled { throw FFmpegInstallError.cancelled }
        if let original {
            try destination.replace(stage, withVersion: executable, at: targetURL, expecting: original)
        } else {
            guard renameatx_np(directory, stagingName, directory, spec.binaryName, UInt32(RENAME_EXCL)) == 0 else {
                throw FFmpegInstallError.invalidBinary("Could not atomically install binary (errno \(errno)).")
            }
        }

        published = true
        progress?(1.0)
        return targetURL
    }
}
