import AppKit
import Foundation

/// Run in a disposable, windowless process. "system" only selects the return
/// convention. The only application asked to exit is this test executable.
@main @MainActor
final class QuitFixture: NSObject, NSApplicationDelegate {
    let source = CommandLine.arguments[1]
    let scenario = CommandLine.arguments[2]
    private var saved = false
    private var replied = false

    static func main() {
        let delegate = QuitFixture()
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)
        app.delegate = delegate
        DispatchQueue.global().asyncAfter(deadline: .now() + 15) { _exit(77) }
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ note: Notification) {
        switch source {
        case "task": Task { @MainActor in NSApp.terminate(nil) }
        case "dispatch": DispatchQueue.main.async { NSApp.terminate(nil) }
        case "timer":
            _ = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: false) { _ in
                MainActor.assumeIsolated { NSApp.terminate(nil) }
            }
        default: _exit(70)
        }
    }

    func applicationShouldTerminate(_ app: NSApplication) -> NSApplication.TerminateReply {
        if saved { return .terminateNow }
        let system = ["system", "systemFailure", "late"].contains(scenario)
        let success = ["user", "system"].contains(scenario)
        let reply = QuitRequest().begin(system: system, timeout: scenario == "late" ? 0.15 : 8, work: {
            if self.scenario == "late" {
                // Return success after the timeout even if our task has been cancelled.
                await withCheckedContinuation { pending in
                    DispatchQueue.global().asyncAfter(deadline: .now() + 0.35) { pending.resume() }
                }
                return true
            }
            try? await Task.sleep(for: .milliseconds(40))
            return success
        }, finish: { permitted in
            guard !self.replied, permitted == success else { _exit(71) }
            self.replied = true
            self.saved = permitted
            if system { app.reply(toApplicationShouldTerminate: permitted) }
            else if permitted { app.terminate(nil) }
            if !permitted {
                // Allow a stale completion time to arrive. A second answer fails the test.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { _exit(0) }
            }
        })
        guard reply == (system ? .terminateLater : .terminateCancel) else { _exit(72) }
        return reply
    }

    func applicationWillTerminate(_ note: Notification) {
        guard saved && replied else { _exit(73) }
    }
}
