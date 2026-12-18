import AppKit

@MainActor
package protocol StudioDefaults: AnyObject {
    func data(forKey defaultName: String) -> Data?
    func bool(forKey defaultName: String) -> Bool
    func set(_ value: Any?, forKey defaultName: String)
}

extension UserDefaults: StudioDefaults {}

/// Capture and Stream share a bundle and therefore a single macOS grant.
/// Remember only whether a prompt was shown. Access itself is never cached here.
@MainActor package enum ScreenAccess {
    case allowed, notRequested, denied

    private static let asked = "didRequestScreenAccess"

    package init(allowed: Bool, defaults: any StudioDefaults) {
        self = allowed ? .allowed : defaults.bool(forKey: Self.asked) ? .denied : .notRequested
    }

    /// Call only after an explicit user action. Mark the request before the
    /// modal system call in case the other workspace receives another click.
    package static func request(in defaults: any StudioDefaults,
                                preflight: () -> Bool = { CGPreflightScreenCaptureAccess() },
                                prompt: () -> Bool = { CGRequestScreenCaptureAccess() }) -> Bool {
        if preflight() { return true }
        guard !defaults.bool(forKey: asked) else { return false }
        defaults.set(true, forKey: asked)
        return prompt()
    }
}
