import Foundation
import Network

enum OpenClawClient {
    @MainActor
    static func probe(settings: SettingsStore) async -> AgentStatus {
        if let cli = HermesClient.which("openclaw") {
            let listening = await portOpen(settings.openClawURL)
            return AgentStatus(
                kind: .openclaw,
                label: "OpenClaw CLI",
                detail: "CLI detected at \(cli). " + (listening ? "Gateway reachable. " : "") + "Model/authentication not tested.",
                ready: false, canSend: true
            )
        }
        if await portOpen(settings.openClawURL) {
            return AgentStatus(
                kind: .openclaw,
                label: "OpenClaw Gateway",
                detail: "Gateway detected; install CLI for handoff, or pull via the local bridge.",
                ready: false
            )
        }
        return AgentStatus(
            kind: .openclaw,
            label: "OpenClaw",
            detail: "Gateway not on \(settings.openClawURL). Agents can still pull via the local bridge.",
            ready: false
        )
    }

    @MainActor
    static func test(settings: SettingsStore) async throws {
        guard let path = HermesClient.which("openclaw") else { throw HermesClient.Failure.empty }
        let reply = try await runCLI(path: path, prompt: HermesClient.testPrompt)
        guard reply.trimmingCharacters(in: .whitespacesAndNewlines) == "NEWSBOT_CONNECTION_OK" else { throw HermesClient.Failure.testReply }
    }

    static func runCLI(path: String, prompt: String) async throws -> String {
        let reply = try await AgentProcess.run(path: path, arguments: ["agent", "--message", prompt])
        guard !reply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw HermesClient.Failure.empty }
        return reply
    }

    static func isAllowedProbeTarget(_ urlString: String) -> Bool {
        guard let parts = URLComponents(string: urlString),
              let rawScheme = parts.scheme?.lowercased(),
              ["ws", "wss", "http", "https"].contains(rawScheme),
              parts.user == nil, parts.password == nil,
              parts.query == nil, parts.fragment == nil,
              let rawHost = parts.host?.lowercased() else { return false }
        let host = rawHost.hasPrefix("[") && rawHost.hasSuffix("]") ? String(rawHost.dropFirst().dropLast()) : rawHost
        return host == "127.0.0.1" || host == "localhost" || host == "::1"
    }

    static func portOpen(_ urlString: String) async -> Bool {
        guard isAllowedProbeTarget(urlString),
              let parts = URLComponents(string: urlString),
              let rawHost = parts.host else { return false }
        let host = rawHost.hasPrefix("[") && rawHost.hasSuffix("]") ? String(rawHost.dropFirst().dropLast()) : rawHost
        let scheme = parts.scheme?.lowercased()
        let port = parts.port ?? (scheme == "wss" || scheme == "https" ? 443 : 18789)
        guard (1...65535).contains(port), let nwPort = NWEndpoint.Port(rawValue: UInt16(port)) else { return false }
        let completion = ProbeCompletion()
        let connection = NWConnection(host: NWEndpoint.Host(host), port: nwPort, using: .tcp)
        return await withTaskCancellationHandler {
            await withCheckedContinuation { cont in
                let finish: @Sendable (Bool) -> Void = { value in
                    guard completion.claim() else { return }
                    connection.cancel()
                    cont.resume(returning: value)
                }
                if Task.isCancelled { finish(false); return }
                connection.stateUpdateHandler = { state in
                    switch state {
                    case .ready:
                        finish(true)
                    case .failed, .cancelled:
                        finish(false)
                    default:
                        break
                    }
                }
                connection.start(queue: .global())
                DispatchQueue.global().asyncAfter(deadline: .now() + 1.2) {
                    finish(false)
                }
            }
        } onCancel: {
            connection.cancel()
        }
    }
}

private final class ProbeCompletion: @unchecked Sendable {
    private let lock = NSLock()
    private var done = false
    func claim() -> Bool { lock.withLock { if done { return false }; done = true; return true } }
}
