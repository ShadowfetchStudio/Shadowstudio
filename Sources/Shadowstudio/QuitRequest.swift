import AppKit

/// A nested AppKit termination loop can block a main-queue caller's own save task.
/// Return from ordinary Quit and request it again only after all saves finish.
/// A system shutdown needs a single AppKit reply, even if a device never finishes.
@MainActor
final class QuitRequest {
    private var deadline: Timer?

    func begin(system: Bool, timeout: TimeInterval = 60,
               work: @escaping @MainActor () async -> Bool,
               finish: @escaping @MainActor (Bool) -> Void) -> NSApplication.TerminateReply {
        let operation = Task {
            guard !Task.isCancelled else { return }
            let saved = await work()
            guard !Task.isCancelled else { return }
            deadline?.invalidate()
            deadline = nil
            finish(saved)
        }
        guard system else { return .terminateCancel }
        let timer = Timer(timeInterval: timeout, repeats: false) { _ in
            MainActor.assumeIsolated {
                operation.cancel()
                finish(false)
            }
        }
        deadline = timer
        RunLoop.main.add(timer, forMode: .modalPanel)
        RunLoop.main.add(timer, forMode: .common)
        return .terminateLater
    }
}
