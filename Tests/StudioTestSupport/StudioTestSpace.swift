import Foundation

/// XCTest can reset TMPDIR. Keep media fixtures on the requested test volume.
/// Each test creates and removes its own unique child, never this directory.
package enum StudioTestSpace {
    package static let root: URL = {
        let env = ProcessInfo.processInfo.environment
        for key in ["STUDIO_TEST_ROOT", "CS_TEST_ROOT"] {
            if let path = env[key], path.hasPrefix("/") {
                return URL(fileURLWithPath: path, isDirectory: true).standardizedFileURL
            }
        }
        return FileManager.default.temporaryDirectory
    }()
}
