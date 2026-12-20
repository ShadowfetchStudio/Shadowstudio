import AppKit

/// A nested AppKit termination loop can block a main-queue caller's own save task.
/// Return from ordinary Quit and request it again only after all saves finish.
/// A system shutdown needs a single AppKit reply, even if a device never finishes.
@MainActor
final class QuitRequest {
    private var deadline: Timer?
    private var committed = false

    func begin(system: Bool, timeout: TimeInterval = 60,
               work: @escaping @MainActor () async -> Bool,
               commit: @escaping @MainActor () async -> Void = {},
               finish: @escaping @MainActor (Bool) -> Void) -> NSApplication.TerminateReply {
        let operation = Task {
            guard !Task.isCancelled else { return }
            let saved = await work()
            guard !Task.isCancelled else { return }
            // Past the last veto all saves have completed. A deadline during
            // teardown must not reopen the workspace with permanently closed rooms.
            committed = saved
            if saved { await commit() }
            guard !Task.isCancelled else { return }
            deadline?.invalidate()
            deadline = nil
            finish(saved)
        }
        guard system else { return .terminateCancel }
        let timer = Timer(timeInterval: timeout, repeats: false) { _ in
            MainActor.assumeIsolated {
                operation.cancel()
                self.deadline = nil
                finish(self.committed)
            }
        }
        deadline = timer
        RunLoop.main.add(timer, forMode: .modalPanel)
        RunLoop.main.add(timer, forMode: .common)
        return .terminateLater
    }
}
