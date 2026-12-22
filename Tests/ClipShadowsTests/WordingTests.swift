import AppKit
import AVFoundation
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
        let inserted = try Regex(#"\\\((?:[^()]|\([^()]*\))*\)"#)
        // One sentence must be an instruction of our own. Text the system supplies does not count.
        let instructions = ["Add", "Allow", "Analyze", "Check", "Choose", "Close", "Convert", "Export", "Finish", "Fix", "Free", "Import",
                            "Mark", "Open", "Put", "Reconnect", "Reinstall", "Recover", "Relink", "Restart", "Retry", "Save", "Select", "Split",
                            "Transcribe", "Trim", "Try", "Update"]
        var checked = 0
        for (name, text) in try sources() {
            for match in text.matches(of: error) {
                let message = String(match.output[1].substring ?? "").replacing(inserted, with: "…")
                let advice = message.split(separator: #/[.…?!]\s+/#).contains { sentence in
                    instructions.contains { sentence.trimmingCharacters(in: .whitespaces).hasPrefix($0 + " ") }
                }
                #expect(text[match.range].hasPrefix("damaged") || advice, "\(name): \(message)")
                checked += 1
            }
        }
        #expect(checked > 60, "checked \(checked)")
    }

    /// AVFoundation and file errors reach people through tools and imports, not only through exports.
    @Test @MainActor func systemErrorsKeepTheirDetailAndGainANextStep() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        let system = NSError(domain: AVFoundationErrorDomain, code: -11800)
        editor.beginTool("Working…") { throw system }
        await editor.toolTask?.value
        #expect(editor.errorBanner == "\(system.localizedDescription). Check that its files and their drive are available, then try again.")
        let bad = fixture.root.appending(path: "Notes.mov")
        try Data("no".utf8).write(to: bad)
        await editor.importFiles([bad], addToTimeline: true)
        #expect(editor.errorBanner?.hasSuffix(" Check the file, then import it again.") == true, "\(editor.errorBanner ?? "none")")
    }

    /// Real failures. Each message keeps the cause and names a step that works for it.
    @Test @MainActor func failedSavesAndOpensSayHowToGoOn() throws {
        let files = FileManager.default
        func failure(_ prepare: (URL, URL) throws -> Void) throws -> (message: String, copyWorks: Bool) {
            let fixture = try Fixture()
            let editor = EditorStore(root: fixture.root, previewEnabled: false)
            editor.makeProject(Fixture.project())
            let url = try #require(editor.revision?.url)
            let folder = url.deletingLastPathComponent()
            defer {
                try? files.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder.path)
                fixture.cleanUp()
            }
            try prepare(url, folder)
            editor.edit("Rename") { $0.name = "Kept" }
            #expect(!editor.flush() && editor.hasUnsavedChanges && editor.project.name == "Kept")
            let message = editor.errorBanner ?? ""
            #expect(message.hasPrefix("Couldn’t save changes. ") && message.contains("Your work is still open."), "\(message)")
            let before = editor.project.id
            editor.duplicateProject()
            return (message, editor.project.id != before)
        }
        let locked = try failure { _, folder in try files.setAttributes([.posixPermissions: 0o500], ofItemAtPath: folder.path) }
        #expect(locked.message.hasSuffix("Allow changes to the library folder in Finder, then choose Save."), "\(locked.message)")
        let folderGone = try failure { _, folder in try files.moveItem(at: folder, to: folder.appendingPathExtension("away")) }
        #expect(folderGone.message.hasSuffix("Reconnect the library’s drive or put its folder back, then choose Save."), "\(folderGone.message)")
        let fileGone = try failure { url, _ in try files.removeItem(at: url) }
        #expect(fileGone.message.hasSuffix("Choose Save a Copy to keep it.") && fileGone.copyWorks, "\(fileGone.message)")
        let changed = try failure { url, _ in try Data("{}".utf8).write(to: url) }
        #expect(changed.message.contains("The project changed on disk. Save a copy to keep both versions.") && changed.copyWorks, "\(changed.message)")

        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        editor.openProject(fixture.root.appending(path: "Missing.json"))
        #expect(editor.errorBanner?.hasSuffix("Choose another project, or restore the file from a backup.") == true, "\(editor.errorBanner ?? "")")
        let bad = fixture.root.appending(path: "Bad.json")
        try Data("{".utf8).write(to: bad)
        editor.openProject(bad)
        #expect(editor.errorBanner?.hasSuffix("Open Projects and use Recover Copy if it is available.") == true, "\(editor.errorBanner ?? "")")
    }

    /// Causes a test must not create for real, and the preview.
    @Test @MainActor func diskAndPreviewProblemsNameTheRightStep() async throws {
        let fixture = try Fixture()
        defer { fixture.cleanUp() }
        let editor = EditorStore(root: fixture.root, previewEnabled: false)
        let library = try #require(editor.library)
        func cocoa(_ code: Int) -> NSError { NSError(domain: NSCocoaErrorDomain, code: code) }
        for (error, step) in [
            (cocoa(NSFileWriteOutOfSpaceError), "Free up space on the library’s disk, then choose Save."),
            (NSError(domain: NSCocoaErrorDomain, code: 512, userInfo: [NSUnderlyingErrorKey: POSIXError(.ENOSPC)]), "Free up space on the library’s disk, then choose Save."),
            (cocoa(NSFileWriteVolumeReadOnlyError), "Make the library’s disk writable, then choose Save."),
            (NSError(domain: "Odd", code: 1), "Check that the library’s drive is connected, then choose Save.")
        ] {
            #expect(ProjectSave.explain(error, library: library)
                == "Couldn’t save changes. \(EditorError.sentence(error)) Your work is still open. Keep Shadow Studio open. \(step)")
        }
        #expect(ProjectSave.explain(cocoa(NSFileWriteFileExistsError), library: library).hasSuffix("Choose Save a Copy to keep it."))
        let closed = ProjectSave(project: Fixture.project(), base: nil, library: nil, generation: 0).finish().failure ?? ""
        #expect(closed.contains("Your work is still open. Export anything you need,"))

        let system = NSError(domain: AVFoundationErrorDomain, code: -11800)
        #expect(editor.explainPreview(system).hasPrefix(EditorError.sentence(system) + " Your project is unchanged. Open it again from Projects."))
        let project = Fixture.project()
        editor.makeProject(project)
        try? FileManager.default.removeItem(at: try #require(editor.resolveMediaURL(for: project.clips[0].mediaId)))
        #expect(editor.explainPreview(system) == EditorError.sentence(system) + " Relink “\(project.clips[0].name)” in the media library.")

        // No visible problem may end in the system's words alone.
        for (name, text) in try sources() {
            for line in text.components(separatedBy: "\n") where line.contains("errorBanner = ") || line.contains("fail(") || line.contains("failure: ") {
                #expect(!line.contains("localizedDescription"), "\(name): \(line)")
            }
        }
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
