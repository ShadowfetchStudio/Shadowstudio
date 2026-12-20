#if DEBUG
import AppKit
import Testing
@testable import Shadowstudio

@MainActor struct CrucibleR21Tests {
    @Test func quitDeadlineCannotReopenClosedRooms() async {
        for allow in [false, true] {
            var commits = 0
            let result: Bool = await withCheckedContinuation { reply in
                _ = QuitRequest().begin(system: true, timeout: 0.05, work: {
                    if !allow { try? await Task.sleep(for: .milliseconds(150)) }
                    return true
                }, commit: {
                    commits += 1
                    try? await Task.sleep(for: .milliseconds(150))
                }, finish: { reply.resume(returning: $0) })
            }
            #expect(result == allow)
            #expect(commits == (allow ? 1 : 0))
        }
    }
}
#endif
