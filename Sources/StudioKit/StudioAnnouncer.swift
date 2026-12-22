import SwiftUI

/// Speaks one short result through VoiceOver. Announce finished and failed jobs, never progress.
@MainActor
package struct StudioAnnouncer {
    private let post: (String) -> Void

    /// Posts to VoiceOver. Pass a closure to record announcements in a test.
    package init(post: @escaping (String) -> Void = { AccessibilityNotification.Announcement($0).post() }) {
        self.post = post
    }

    /// Announces the text. Empty text is ignored.
    package func announce(_ text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.isEmpty { post(text) }
    }
}
