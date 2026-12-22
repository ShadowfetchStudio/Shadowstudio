import Combine

/// What the app-wide support report may know about Voice. Never add a script, voice or file.
extension VoiceDesk {
    package var supportStatus: String {
        let library = store.libraryIssue != nil ? "library unavailable" : store.libraryReady ? "library open" : "library opening"
        return library + ", voice engine " + (store.engineReady ? "ready" : "not ready")
    }
    package var supportProblems: AnyPublisher<String, Never> {
        Publishers.Merge3(store.$errorBanner, store.$libraryIssue, recorder.$permissionError)
            .compactMap { $0 }.eraseToAnyPublisher()
    }
}
