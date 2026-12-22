import AppKit
import Foundation
import SwiftUI
import Testing
@testable import ClipShadows

/// Text people read in Edit: current names, and a next step with every problem.
@Suite(.serialized, .hangGuard)
struct WordingTests {
    private func sources() throws -> [(name: String, text: String)] {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appending(path: "Sources/ClipShadows")
        return try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "swift" }
            .map { ($0.lastPathComponent, try String(contentsOf: $0, encoding: .utf8)) }
    }

    @Test func everyErrorSaysWhatToDo() throws {
        let error = try Regex(#"(?:EditorError|damaged)\(\s*"((?:[^"\\]|\\\([^)]*\)|\\.)*)""#)
        // A message is either an instruction or a problem followed by one.
        let instructions = ["Add", "Allow", "Check", "Choose", "Finish", "Reconnect", "Save", "Select"]
        var checked = 0
        for (name, text) in try sources() {
            for match in text.matches(of: error) {
                let message = String(match.output[1].substring ?? "")
                let sentences = message.split(separator: ". ").count
                let adviceAdded = text[match.range].hasPrefix("damaged")
                #expect(adviceAdded || sentences > 1 || instructions.contains { message.hasPrefix($0 + " ") },
                        "\(name): \(message)")
                checked += 1
            }
        }
        #expect(checked > 60, "checked \(checked)")
    }

    @Test func damagedProjectsAndPackagesNameTheRightRecovery() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let library = try ProjectLibrary(root: fixture.root)
        var project = Fixture.project()
        project.clips.append(project.clips[0])
        #expect(throws: EditorError("This project lists the same item twice. Open Projects and use Recover Copy if it is available.")) {
            try library.validate(project)
        }
        project = Fixture.project()
        project.formatVersion = 100
        #expect(throws: EditorError.newerProject) { try library.validate(project) }

        // A package has no previous save, so it must not point at one.
        let package = fixture.root.appending(path: "Broken.clipshadows", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: package.appending(path: "Media"), withIntermediateDirectories: true)
        project.formatVersion = ClipProject.currentVersion
        project.clips[0].speed = 0
        try ProjectLibrary.encoded(project).write(to: package.appending(path: "project.json"))
        await #expect(throws: EditorError("This project package is damaged. Save the package again from the original project.")) {
            _ = try await ProjectPackage.read(package, into: library)
        }
    }

    /// The six apps are rooms of Shadow Studio now. File types and folders keep their old names.
    @Test func oldProductNamesAreNotShown() throws {
        let old = try Regex(#""[^"\n]*(?:ClipShadows|VideoShadows|WireShadows|VoiceShadows|SnapShadows|StreamShadows)[^"\n]*""#)
        for (name, text) in try sources() {
            for line in text.split(separator: "\n") where !line.trimmingCharacters(in: .whitespaces).hasPrefix("//") {
                #expect(line.firstMatch(of: old) == nil, "\(name): \(line)")
            }
        }
    }

    /// ⌥⌘I shows and hides the inspector in every room. Edit also keeps ⌥⌘2.
    @Test @MainActor func inspectorShortcutMatchesTheOtherRooms() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        editor.makeProject(Fixture.project())
        let window = await HostedWindow.show(ClipShadowsRootView().environmentObject(editor), size: CGSize(width: 1300, height: 850))
        defer { window.close() }
        let shown = editor.showInspector
        #expect(window.performKeyEquivalent(with: HostedWindow.keyDown(34, [.option, .command], in: window)))
        await window.settle(0.2)
        #expect(editor.showInspector == !shown)
        let commands = try #require(try sources().first { $0.name == "EditorCommands.swift" }?.text)
        #expect(commands.contains(#"store.showInspector.toggle() }"# + "\n                .keyboardShortcut(\"2\", modifiers: [.option, .command])"))
    }

    @Test @MainActor func aHiddenEditorLeavesTheInspectorKeyToOtherRooms() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        let window = await HostedWindow.show(ClipShadowsRootView(active: false).environmentObject(editor).disabled(true),
                                             size: CGSize(width: 1300, height: 850))
        defer { window.close() }
        let shown = editor.showInspector
        _ = window.performKeyEquivalent(with: HostedWindow.keyDown(34, [.option, .command], in: window))
        await window.settle(0.2)
        #expect(editor.showInspector == shown)
    }
}
