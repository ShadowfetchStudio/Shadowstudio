import AppKit
import UniformTypeIdentifiers

/// Each request gets its own panel. The caller chooses a sheet or modal
/// presentation and keeps ownership of permission, validation and writes.
@MainActor
package enum StudioPanel {
    package static func files(_ types: [UTType] = [], title: String? = nil, prompt: String? = nil,
                              multiple: Bool = false, message: String? = nil) -> NSOpenPanel {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = types
        panel.allowsMultipleSelection = multiple
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        return configure(panel, title, prompt, message)
    }

    package static func folder(_ title: String? = nil, prompt: String? = nil, creating: Bool? = nil,
                               directory: URL? = nil, message: String? = nil) -> NSOpenPanel {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        if let creating { panel.canCreateDirectories = creating }
        if let directory { panel.directoryURL = directory }
        return configure(panel, title, prompt, message)
    }

    package static func save(_ name: String, types: [UTType], title: String? = nil, prompt: String? = nil,
                             creating: Bool? = nil, message: String? = nil) -> NSSavePanel {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = name
        panel.allowedContentTypes = types
        if let creating { panel.canCreateDirectories = creating }
        return configure(panel, title, prompt, message)
    }

    private static func configure<T: NSSavePanel>(_ panel: T, _ title: String?, _ prompt: String?, _ message: String?) -> T {
        if let title { panel.title = title }
        if let prompt { panel.prompt = prompt }
        if let message { panel.message = message }
        return panel
    }
}
