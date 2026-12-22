import Combine

/// What the app-wide support report may know about Wire. Never add a story, source or search.
extension NewsDesk {
    package var supportStatus: String {
        guard let engine = session.engine else { return session.blocked ? "library unavailable" : "library not opened" }
        return engine.isFetching ? "library open, refreshing" : "library open"
    }
    package var supportProblems: AnyPublisher<String, Never> {
        session.$reader.compactMap { $0 }.map { $0.$problem }.switchToLatest()
            .merge(with: session.$error).filter { !$0.isEmpty }.eraseToAnyPublisher()
    }
}
