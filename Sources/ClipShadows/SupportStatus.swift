import Combine

/// What the app-wide support report may know about Edit. Never add a project, file or caption.
extension EditDesk {
    package var supportStatus: String {
        store.isExporting ? "exporting" : store.isImporting ? "importing" : store.saveFailed ? "last save failed" : "ready"
    }
    package var supportProblems: AnyPublisher<String, Never> {
        store.$errorBanner.compactMap { $0 }.eraseToAnyPublisher()
    }
}
