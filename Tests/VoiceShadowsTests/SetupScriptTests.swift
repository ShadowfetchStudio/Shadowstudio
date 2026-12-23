import Foundation
import StudioKit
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
    let support = StudioLocations.standardSupportFolder(environment: [:], app: StudioCopy.shipped)
    let relative = support.pathComponents.suffix(2).joined(separator: "/")
    let expected = StudioLocations.standard(support: library.appendingPathComponent(relative), bundleResources: scripts)
    #expect(fm.fileExists(atPath: expected.runtimeDir.path), "Installed elsewhere: \(text)")
    #expect(try fm.contentsOfDirectory(atPath: library.path) == ["Shadowstudio"])
    #expect(try !String(contentsOf: script, encoding: .utf8).contains("VoiceShadows"))
}

private let runtimeSources = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().appendingPathComponent("Resources/runtime")

/// Problems in a lock file, compared with the pins it was made from.
private func lockProblems(_ lock: String, pins: String) -> [String] {
    func names(_ text: String) -> [String] {
        text.split(separator: "\n").filter { !$0.hasPrefix("#") && !$0.hasPrefix(" ") }
            .map { $0.replacingOccurrences(of: "\\", with: "").trimmingCharacters(in: .whitespaces) }
    }
    var problems: [String] = []
    if names(lock).sorted() != names(pins).sorted() { problems.append("Versions differ from requirements.in") }
    var hashes: [String: Int] = [:], current = ""
    for line in lock.split(separator: "\n") where !line.hasPrefix("#") {
        if !line.hasPrefix(" ") { current = String(line.prefix { $0 != " " }); hashes[current] = 0 }
        else if line.wholeMatch(of: /\ +--hash=sha256:[0-9a-f]{64}( \\)?/) != nil { hashes[current, default: 0] += 1 }
        else if line.wholeMatch(of: /\ +#.*/) == nil { problems.append("Unexpected line: \(line)") }
    }
    problems += hashes.filter { $0.value == 0 }.map { "No hash for \($0.key)" }
    return problems + names(lock).filter { $0.wholeMatch(of: /[a-z0-9-]+==[0-9][0-9.]*/) == nil }.map { "Not a pin: \($0)" }
}

@Test func everyVoicePackageIsPinnedWithAHash() throws {
    let lock = try String(contentsOf: runtimeSources.appendingPathComponent("requirements.txt"), encoding: .utf8)
    let pins = try String(contentsOf: runtimeSources.appendingPathComponent("requirements.in"), encoding: .utf8)
    #expect(lockProblems(lock, pins: pins) == [])
    #expect(lock.matches(of: /==/).count == 50)
    #expect(!lock.contains("/private/") && !lock.contains("/Users/") && !lock.contains("/Volumes/"))

    let drifted = lock.replacingOccurrences(of: "idna==3.22", with: "idna==3.23")
    #expect(lockProblems(drifted, pins: pins) == ["Versions differ from requirements.in"])
    var lines = lock.components(separatedBy: "\n")
    let idna = try #require(lines.firstIndex { $0.hasPrefix("idna==") })
    while lines[idna + 1].contains("--hash") { lines.remove(at: idna + 1) }
    #expect(lockProblems(lines.joined(separator: "\n"), pins: pins) == ["No hash for idna==3.22"])
}

/// Stand-ins for uv and Python record the install and stop a failed one. Nothing is downloaded.
@Test(arguments: [0, 1]) func setupInstallsOnlyHashedWheels(_ status: Int32) throws {
    let fm = FileManager.default
    let base = StudioTestSpace.root.appendingPathComponent("vs-setup-\(UUID())")
    defer { try? fm.removeItem(at: base) }
    let tools = base.appendingPathComponent("tools"), runtime = base.appendingPathComponent("Runtime")
    try fm.createDirectory(at: tools, withIntermediateDirectories: true)
    func tool(_ name: String, _ text: String) throws {
        let url = tools.appendingPathComponent(name)
        try Data("#!/bin/bash\n\(text)\n".utf8).write(to: url)
        try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: url.path)
    }
    try tool("uname", "echo arm64")
    try tool("uv", """
        echo "$*" >> '\(base.path)/uv.log'
        if [[ $1 == venv ]]; then
            mkdir -p "${@: -1}/bin"
            printf '#!/bin/bash\\necho python >> "%s"\\n' '\(base.path)/uv.log' > "${@: -1}/bin/python"
            chmod +x "${@: -1}/bin/python"
        else
            exit \(status)
        fi
        """)
    // Twice, because people run setup again to repair or change the model.
    for _ in 0..<2 {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = [runtimeSources.appendingPathComponent("setup.sh").path, "8bit", "--runtime-dir", runtime.path]
        process.environment = ["HOME": base.path, "PATH": tools.path + ":/usr/bin:/bin"]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        #expect(process.terminationStatus == status)
    }
    let log = try String(contentsOf: base.appendingPathComponent("uv.log"), encoding: .utf8).split(separator: "\n")
    let installs = log.filter { $0.hasPrefix("pip install") }
    #expect(installs.count == 2)
    for line in installs {
        #expect(line.contains("--require-hashes") && line.contains("--only-binary :all:"))
        #expect(line.hasSuffix("-r \(runtimeSources.path)/requirements.txt"))
    }
    // The model download must not start after a refused install.
    #expect(log.filter { $0 == "python" }.count == (status == 0 ? 2 : 0))
}
