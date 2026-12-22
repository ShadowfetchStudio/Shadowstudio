import Foundation
import os

/// Keeps the Mac awake for one job. The display may still sleep.
/// Call `end()` in a `defer` so finish, failure and cancel all release it. Losing the last reference also does.
package final class IdleSleepAssertion: Sendable {
    /// Takes and releases the system activity. Replace it to count both in a test.
    package struct System: Sendable {
        package var begin: @Sendable (_ reason: String) -> any NSObjectProtocol
        package var end: @Sendable (any NSObjectProtocol) -> Void

        package init(begin: @escaping @Sendable (_ reason: String) -> any NSObjectProtocol,
                     end: @escaping @Sendable (any NSObjectProtocol) -> Void) {
            self.begin = begin
            self.end = end
        }

        /// The real macOS activity.
        package static let live = System(
            begin: { ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .idleSystemSleepDisabled], reason: $0) },
            end: { ProcessInfo.processInfo.endActivity($0) }
        )
    }

    private let system: System
    private let token: OSAllocatedUnfairLock<(any NSObjectProtocol)?>

    /// Starts keeping the Mac awake. The reason appears in `pmset -g assertions`.
    package init(reason: String, system: System = .live) {
        self.system = system
        token = OSAllocatedUnfairLock(uncheckedState: system.begin(reason))
    }

    /// Lets the Mac sleep again. Later calls do nothing.
    package func end() {
        let held = token.withLockUnchecked { state in
            defer { state = nil }
            return state
        }
        if let held { system.end(held) }
    }

    deinit { end() }
}
