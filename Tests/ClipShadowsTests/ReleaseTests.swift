import Foundation
import StudioTestSupport
import Testing
@testable import ClipShadows

@Suite(.hangGuard)
struct ReleaseTests {
    @Test func identityAndReleaseNotesMatch() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let data = try Data(contentsOf: root.appending(path: "Info.plist"))
        let info = try #require(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        let version = try #require(info["CFBundleShortVersionString"] as? String)
        let build = try #require(info["CFBundleVersion"] as? String)
        let notes = try String(contentsOf: root.appending(path: "CHANGELOG.md"), encoding: .utf8)
        // Changes for the next build collect under Unreleased until its version is assigned.
        let heading = try #require(notes.split(separator: "\n").first { $0.hasPrefix("## ") && $0 != "## Unreleased" })
        #expect(heading.hasPrefix("## \(version) "))
        #expect(heading.contains("Build \(build) "))
        let readme = try String(contentsOf: root.appending(path: "README.md"), encoding: .utf8)
        #expect(info["CFBundleExecutable"] as? String == "Shadowstudio")
        #expect(readme.contains("**\(version) build \(build)**"))
        #expect(info["CFBundleIconFile"] as? String == "Shadowstudio.icns")
        #expect(FileManager.default.fileExists(atPath: root.appending(path: "scripts/Icon.swift").path))
        #expect(info["CFBundleIdentifier"] as? String == "studio.shadowfetch.shadowstudio")
        #expect(info["LSMinimumSystemVersion"] as? String == "15.0")
        #expect(info["NSSpeechRecognitionUsageDescription"] as? String != nil)
        #expect(info["NSMicrophoneUsageDescription"] as? String != nil)
        let entitlements = try Data(contentsOf: root.appending(path: "Resources/Shadowstudio.entitlements"))
        let permissions = try #require(PropertyListSerialization.propertyList(from: entitlements, format: nil) as? [String: Any])
        // Hardened Runtime refuses these devices without a matching entitlement, whatever the user allows.
        #expect(permissions["com.apple.security.device.audio-input"] as? Bool == true)
        #expect(permissions["com.apple.security.device.camera"] as? Bool == true)
        #expect(permissions["com.apple.security.get-task-allow"] == nil)
        #expect(permissions["com.apple.security.cs.disable-library-validation"] == nil)
    }

    @Test func privacyGuidanceNamesTheInstalledApplication() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let info = try PropertyListSerialization.propertyList(from: Data(contentsOf: root.appending(path: "Info.plist")), format: nil)
        let properties = try #require(info as? [String: Any])
        #expect(properties["CFBundleDisplayName"] as? String == "Shadow Studio")
        for key in ["NSMicrophoneUsageDescription", "NSCameraUsageDescription", "NSSpeechRecognitionUsageDescription",
                    "NSScreenCaptureUsageDescription", "NSAudioCaptureUsageDescription", "NSRemovableVolumesUsageDescription"] {
            #expect((properties[key] as? String)?.isEmpty == false, "Missing usage explanation for \(key)")
        }
        // Inspect UI copy without requesting access to any device.
        let sources = root.appending(path: "Sources")
        let paths = try #require(FileManager.default.enumerator(atPath: sources.path))
        for case let path as String in paths where path.hasSuffix(".swift") {
            let text = try String(contentsOf: sources.appending(path: path), encoding: .utf8)
            for line in text.split(separator: "\n") where line.contains("System Settings") && line.contains("\"") {
                #expect(!line.contains(/(Clip|Snap|Video|Voice|Wire|Stream)Shadows/),
                        "Privacy instructions in \(path) still name a separate app.")
            }
        }
    }

    @Test func stagedBundlePublication() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let fs = FileManager.default
        let temporary = StudioTestSpace.root.appending(path: "bundle check \(UUID().uuidString)")
        // The Swift interpreter creates its own temporary directories alongside the fixture.
        let scratch = temporary.appending(path: "staging volume")
        try fs.createDirectory(at: scratch, withIntermediateDirectories: true)
        defer { try? fs.removeItem(at: temporary) }
        func check(in directory: URL, expecting status: Int32) throws {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/swift")
            process.arguments = [root.appending(path: "scripts/promote.swift").path, "--test", directory.path]
            var environment = ProcessInfo.processInfo.environment
            environment["TMPDIR"] = temporary.path + "/"
            process.environment = environment
            let errors = Pipe()
            process.standardError = errors
            try process.run()
            let message = String(decoding: errors.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            process.waitUntilExit()
            #expect(process.terminationReason == .exit)
            #expect(process.terminationStatus == status, "\(message)")
            if status != 0 { #expect(message.contains("Cannot run bundle checks")) }
        }
        try check(in: scratch, expecting: 0)
        // A bad test volume must fail cleanly, without silently using the boot disk.
        let blocked = scratch.appending(path: "file")
        try Data([1]).write(to: blocked)
        try check(in: blocked, expecting: 1)
        #expect(try fs.contentsOfDirectory(atPath: scratch.path) == ["file"])
        #expect(try Data(contentsOf: blocked) == Data([1]))
    }
}
