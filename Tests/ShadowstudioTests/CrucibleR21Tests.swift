#if DEBUG
import AppKit
import Testing
@testable import Shadowstudio

@MainActor struct CrucibleR21Tests {
    /// Work and teardown wait for the deadline's reply instead of racing it. On a stalled main
    /// thread, saves that finish late can be served before an overdue deadline, and quitting is
    /// then correct, so fixed delays cannot decide which side must win.
    @Test func quitDeadlineCannotReopenClosedRooms() async {
        for allow in [false, true] {
            var commits = 0
            var replies = 0
            var worked = false
            func waitForReply() async {
                for _ in 0..<2_000 where replies == 0 { try? await Task.sleep(for: .milliseconds(5)) }
            }
            let result: Bool = await withCheckedContinuation { reply in
                // The allowed case needs its work to finish before the deadline, even on a slow runner.
                _ = QuitRequest().begin(system: true, timeout: allow ? 2 : 0.05, work: {
                    if !allow { await waitForReply() }
                    worked = true
                    return true
                }, commit: {
                    commits += 1
                    await waitForReply()
                }, finish: {
                    replies += 1
                    if replies == 1 { reply.resume(returning: $0) }
                })
            }
            // Let the work that lost to the deadline return, then prove it changed nothing.
            for _ in 0..<2_000 where !worked { try? await Task.sleep(for: .milliseconds(5)) }
            try? await Task.sleep(for: .milliseconds(50))
            #expect(worked)
            #expect(result == allow)
            #expect(commits == (allow ? 1 : 0))
            #expect(replies == 1)
        }
    }
}
#endif
