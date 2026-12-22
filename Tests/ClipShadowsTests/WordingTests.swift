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
