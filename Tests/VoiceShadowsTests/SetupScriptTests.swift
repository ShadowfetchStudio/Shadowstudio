import Foundation
import StudioTestSupport
import Testing
@testable import VoiceShadows

/// Runs a bundled copy of the script on a pretend Intel Mac, so it stops before any download.
@Test func bundledSetupScriptUsesStudiosRuntimeFolder() throws {
    let fm = FileManager.default
    let base = StudioTestSpace.root.appendingPathComponent("vs-setup-\(UUID())")
    defer { try? fm.removeItem(at: base) }
    let home = base.appendingPathComponent("home"), tools = base.appendingPathComponent("tools")
    let scripts = base.appendingPathComponent("Shadow Studio.app/Contents/Resources/runtime")
    for folder in [home, tools, scripts] { try fm.createDirectory(at: folder, withIntermediateDirectories: true) }
    let source = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().appendingPathComponent("Resources/runtime/setup.sh")
    let script = scripts.appendingPathComponent("setup.sh")
    try fm.copyItem(at: source, to: script)
    let uname = tools.appendingPathComponent("uname")
    try Data("#!/bin/sh\necho x86_64\n".utf8).write(to: uname)
    try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: uname.path)

    let process = Process(), output = Pipe()
    process.executableURL = URL(fileURLWithPath: "/bin/bash")
    process.arguments = [script.path]
    process.environment = ["HOME": home.path, "PATH": tools.path + ":/usr/bin:/bin"]
    process.standardOutput = output
    process.standardError = output
    try process.run()
    let text = String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
    process.waitUntilExit()
    #expect(process.terminationStatus == 1)

    let library = home.appendingPathComponent("Library/Application Support")
    let support = StudioLocations.standardSupportFolder(environment: [:])
    let relative = support.pathComponents.suffix(2).joined(separator: "/")
    let expected = StudioLocations.standard(support: library.appendingPathComponent(relative), bundleResources: scripts)
    #expect(fm.fileExists(atPath: expected.runtimeDir.path), "Installed elsewhere: \(text)")
    #expect(try fm.contentsOfDirectory(atPath: library.path) == ["Shadowstudio"])
    #expect(try !String(contentsOf: script, encoding: .utf8).contains("VoiceShadows"))
}
