import SwiftUI

/// The questions and results around moving library files to the Trash.
enum TrashPrompt: Equatable {
    case project(ProjectLibrary.Entry, LibraryFiles)
    case media(LibraryFiles)
    case nothingUnused
    case problem(String)

    var title: String {
        switch self {
        case .project(let entry, _): "Move “\(entry.name)” to the Trash?"
        case .media: "Move unused media to the Trash?"
        case .nothingUnused: "No unused media"
        case .problem: "Couldn’t finish"
        }
    }

    var message: String {
        switch self {
        case .project(let entry, let files):
            "The project uses \(files.size). Its media stays in the library. To restore the project, find the files that start with “\(ProjectLocation.filename(entry.name))” in the Trash and choose Put Back."
        case .media(let files):
            "No project uses \(files.title) (\(files.size)) that Shadow Studio copied into its library. Your original files stay where they are."
        case .nothingUnused: "Media stays in the library while a project, its previous save or Undo needs it."
        case .problem(let text): text
        }
    }

    /// Asks about media no project needs. `nil` when `quiet` and there is none.
    @MainActor static func unusedMedia(in store: EditorStore, quiet: Bool = false) async -> TrashPrompt? {
        do {
            let files = try await store.unusedMedia()
            return files.urls.isEmpty ? (quiet ? nil : .nothingUnused) : .media(files)
        } catch { return .problem(error.localizedDescription) }
    }

    /// Runs after the person confirms. Returns the next question or a problem.
    @MainActor func confirm(in store: EditorStore) async -> TrashPrompt? {
        do {
            switch self {
            case .project(let entry, _):
                try await store.trashProject(entry.url)
                return await Self.unusedMedia(in: store, quiet: true)
            case .media(let files): try await store.trashUnusedMedia(files)
            case .nothingUnused, .problem: break
            }
            return nil
        } catch { return .problem(error.localizedDescription) }
    }
}

extension View {
    func trashPrompt(_ prompt: Binding<TrashPrompt?>, moved: @escaping () -> Void) -> some View {
        modifier(TrashPromptAlert(prompt: prompt, moved: moved))
    }
}

private struct TrashPromptAlert: ViewModifier {
    @EnvironmentObject private var store: EditorStore
    @Binding var prompt: TrashPrompt?
    let moved: () -> Void

    func body(content: Content) -> some View {
        content.alert(prompt?.title ?? "", isPresented: Binding(get: { prompt != nil }, set: { if !$0 { prompt = nil } }),
                      presenting: prompt) { current in
            switch current {
            case .project, .media:
                Button("Move to Trash", role: .destructive) {
                    Task {
                        let next = await current.confirm(in: store)
                        moved()
                        prompt = next
                    }
                }
                Button("Cancel", role: .cancel) {}
            case .nothingUnused, .problem: Button("OK") {}
            }
        } message: { Text($0.message) }
    }
}
