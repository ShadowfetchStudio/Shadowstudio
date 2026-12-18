import AppKit
import Testing
import UniformTypeIdentifiers
@testable import StudioKit

@MainActor @Suite(.serialized)
struct StudioPanelTests {
    @Test func newPanelForEachSelection() {
        _ = NSApplication.shared
        let voice = StudioPanel.files([.wav, .audio], title: "Audio", prompt: "Import", multiple: true, message: "Select sources")
        let folder = StudioPanel.folder("Backups", prompt: "Store", creating: true)
        let single = StudioPanel.files([.movie], title: "Relink")
        #expect(voice !== single && folder !== single)
        #expect(voice.canChooseFiles && !voice.canChooseDirectories && voice.allowsMultipleSelection)
        #expect(voice.allowedContentTypes == [.wav, .audio])
        #expect(voice.title == "Audio" && voice.prompt == "Import" && voice.message == "Select sources")
        #expect(folder.canChooseDirectories && !folder.canChooseFiles && !folder.allowsMultipleSelection)
        #expect(folder.canCreateDirectories && folder.prompt == "Store")
        #expect(single.allowedContentTypes == [.movie] && !single.allowsMultipleSelection)
        #expect(!voice.isVisible && !single.isVisible && !folder.isVisible)
    }

    @Test func exportFormatAndLabelRemainIndependent() {
        _ = NSApplication.shared
        let panel = StudioPanel.save("Example.wav", types: [.wav], title: "Export", prompt: "Save", message: "One file")
        #expect(panel.nameFieldStringValue == "Example.wav")
        #expect(panel.allowedContentTypes == [.wav])
        #expect(panel.title == "Export" && panel.prompt == "Save" && panel.message == "One file")
        #expect(!panel.isVisible)
    }
}
