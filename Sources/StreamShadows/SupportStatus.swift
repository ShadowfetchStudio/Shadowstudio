import Combine

/// What the app-wide support report may know about Stream. Never add a destination, address or key.
extension BroadcastDesk {
    package var supportStatus: String {
        let stream = switch model.streamState {
        case .idle: "not streaming"
        case .starting: "starting"
        case .live: "live"
        case .reconnecting: "reconnecting"
        case .stopping: "stopping"
        case .error: "stream failed"
        }
        return stream + (model.recordingState.isActive ? ", recording" : ", not recording")
    }
    package var supportProblems: AnyPublisher<String, Never> {
        let stream = model.$streamState.compactMap { state -> String? in
            if case .error(let text) = state { return text }
            return nil
        }
        let recording = model.$recordingState.compactMap { state -> String? in
            if case .error(let text) = state { return text }
            return nil
        }
        return stream.merge(with: recording).eraseToAnyPublisher()
    }
}
