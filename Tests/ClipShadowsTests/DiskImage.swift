import Foundation
import Testing
@testable import ClipShadows

/// Manual fault tests only. A refused mount fails the test. Do not fall back to
/// an administrative tool, retry authorization or create a global mount point.
struct DiskImage {
    let file: URL
    let name: String

    init(in root: URL, format: String) throws {
        let small = format == "HFS+"
        file = root.appending(path: small ? "small.dmg" : "volume.sparseimage")
        name = small ? "CSFull" : "CST" + UUID().uuidString.prefix(6)
        let size = small ? ["-size", "4m"] : ["-size", "128m", "-type", "SPARSE"]
        try Self.run(["create", "-quiet"] + size + ["-fs", format, "-volname", name, "-o", file.path])
    }

    struct Mount: Sendable {
        let file: URL
        let url: URL
        let device: dev_t

        var isCurrent: Bool {
            var target = stat()
            return lstat(url.path, &target) == 0 && target.st_dev == device
        }

        func detach(interrupt: Bool = true) throws {
            let info = try DiskImage.run(["info", "-plist"])
            guard isCurrent, DiskImage.matches(info, file: file, mount: url) else {
                throw EditorError("The fixture volume changed before detach.")
            }
            try DiskImage.run(interrupt ? ["detach", "-force", url.path] : ["detach", url.path])
        }

        func cleanUp() {
            guard isCurrent else { return }
            do { try detach(interrupt: false) }
            catch { Issue.record(error) }
        }
    }

    static func matches(_ info: Data, file: URL, mount: URL) -> Bool {
        guard let dict = try? PropertyListSerialization.propertyList(from: info, format: nil) as? [String: Any],
              let images = dict["images"] as? [[String: Any]] else { return false }
        return images.contains { image in
            guard let path = image["image-path"] as? String, realPath(URL(fileURLWithPath: path)) == realPath(file),
                  let volumes = image["system-entities"] as? [[String: Any]] else { return false }
            return volumes.contains {
                guard let point = $0["mount-point"] as? String else { return false }
                return realPath(URL(fileURLWithPath: point)) == realPath(mount)
            }
        }
    }

    /// Foundation shortens /private/var to /var and hdiutil does not, so compare what the system resolves.
    static func realPath(_ url: URL) -> String {
        guard let path = realpath(url.path, nil) else { return url.standardizedFileURL.path }
        defer { free(path) }
        return String(cString: path)
    }

    /// The mounted volumes that one `hdiutil attach -plist` reported.
    static func devices(_ attached: Data) -> [String] {
        let dict = try? PropertyListSerialization.propertyList(from: attached, format: nil) as? [String: Any]
        let volumes = dict?["system-entities"] as? [[String: Any]] ?? []
        return volumes.compactMap { $0["mount-point"] == nil ? nil : $0["dev-entry"] as? String }
    }

    @discardableResult
    private static func run(_ arguments: [String]) throws -> Data {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/hdiutil")
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        let pipe = Pipe()
        process.standardOutput = pipe
        try process.run()
        let output = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw EditorError("hdiutil \(arguments[0]) failed") }
        return output
    }

    func attach() throws -> Mount {
        // A sibling prevents recursive fixture cleanup from traversing a mount
        // if a busy or substituted volume could not safely be detached.
        let mount = file.deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "cs-volume-\(UUID())")
        try FileManager.default.createDirectory(at: mount, withIntermediateDirectories: false)
        var parent = stat(), target = stat()
        guard lstat(mount.path, &parent) == 0 else { throw EditorError("Missing fixture directory.") }
        let attached: Data
        do { attached = try Self.run(["attach", "-plist", "-nobrowse", "-mountpoint", mount.path, file.path]) }
        catch { _ = rmdir(mount.path); throw error }
        do {
            let info = try Self.run(["info", "-plist"])
            guard lstat(mount.path, &target) == 0, target.st_dev != parent.st_dev,
                  Self.matches(info, file: file, mount: mount) else {
                throw EditorError("The test image did not mount at the requested location.")
            }
            guard try mount.resourceValues(forKeys: [.volumeNameKey]).volumeName == name else {
                throw EditorError("Unexpected test volume name.")
            }
            return Mount(file: file, url: mount, device: target.st_dev)
        } catch {
            // Eject exactly what this attach mounted, even if the checks above could not recognize it.
            for device in Self.devices(attached) {
                do { try Self.run(["detach", device]) } catch { Issue.record(error, "\(device) is still mounted") }
            }
            _ = rmdir(mount.path)
            throw error
        }
    }
}
