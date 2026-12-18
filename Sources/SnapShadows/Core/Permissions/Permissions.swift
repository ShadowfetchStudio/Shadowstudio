import AppKit
import AVFoundation
import Observation
import StudioKit

@MainActor
protocol PermissionChecking: AnyObject {
    func authorize(_ request: CaptureRequest) async throws
}

@MainActor @Observable
final class Permissions: PermissionChecking {
    private(set) var screenAccess: ScreenAccess
    var screenAllowed: Bool { screenAccess == .allowed }
    private(set) var microphoneStatus: AVAuthorizationStatus = .notDetermined
    private let defaults: any PreferenceStore

    init(defaults: any PreferenceStore = UserDefaults.standard) {
        self.defaults = defaults
        screenAccess = ScreenAccess(allowed: false, defaults: defaults)
    }

    var microphoneLabel: String {
        switch microphoneStatus {
        case .authorized: "Allowed"
        case .denied: "Denied"
        case .restricted: "Restricted"
        default: "Not requested"
        }
    }

    func refresh() {
        screenAccess = ScreenAccess(allowed: CGPreflightScreenCaptureAccess(), defaults: defaults)
        microphoneStatus = AVCaptureDevice.authorizationStatus(for: .audio)
    }

    /// Only call from an explicit capture or permission action.
    func requestScreen(using request: (any PreferenceStore) -> Bool = { ScreenAccess.request(in: $0) }) {
        screenAccess = ScreenAccess(allowed: request(defaults), defaults: defaults)
    }

    func authorize(_ request: CaptureRequest) async throws {
        refresh()
        // Window captures use the system picker and its user-approved filter.
        // Only custom display and region selection need broad screen access.
        if request.target != .window {
            if screenAccess == .notRequested { requestScreen() }
            guard screenAllowed else { throw CaptureIssue.screenPermission }
        }
        if request.mode == .recording && request.video.microphone {
            if microphoneStatus == .notDetermined {
                _ = await AVCaptureDevice.requestAccess(for: .audio)
                refresh()
            }
            guard microphoneStatus == .authorized else { throw CaptureIssue.microphonePermission }
            guard AVCaptureDevice.default(for: .audio) != nil else { throw CaptureIssue.missingMicrophone }
        }
    }

    func openPrivacy(microphone: Bool) {
        let pane = microphone ? "Privacy_Microphone" : "Privacy_ScreenCapture"
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)") {
            NSWorkspace.shared.open(url)
        }
    }
}
