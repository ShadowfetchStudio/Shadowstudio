import Foundation

/// macOS picks the design of controls, toolbars and columns from the SDK version of the running program. The app is
/// stamped 15.0, and Xcode's own test runners are newer. scripts/test-interface.sh runs the tests in runners like the app.
public enum AppDesign {
    public static let isDrawn: Bool = {
        typealias Version = @convention(c) () -> UInt32
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "dyld_get_program_sdk_version") else { return false }
        return unsafeBitCast(symbol, to: Version.self)() == 0x000F_0000
    }()
    public static let elsewhere = "Not tested in this runner, which draws newer controls than the app. Run scripts/test-interface.sh."
}
