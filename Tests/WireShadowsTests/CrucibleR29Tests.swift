import Darwin
import Foundation
import StudioTestSupport
import Testing
@testable import WireShadows

@Suite("Crucible R29 — SkillInstaller security boundaries")
struct CrucibleR29SkillInstallerTests {
    /// SS29-01: SkillInstaller must write SKILL.md with owner-only permissions (0o600)
    /// and refuse to follow or clobber symlinks at the file or parent directory.
    @Test func installUsesOwnerOnlyPermissionsAndRefusesSymlinks() throws {
        let root = StudioTestSpace.root.appending(path: "r29-skill-\(UUID())", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)

        // 1. Fresh install must produce 0o600 permissions.
        let regularDir = root.appending(path: "regular", directoryHint: .isDirectory)
        let regularFile = regularDir.appending(path: "SKILL.md")
        #expect(try SkillInstaller.install("secret-token-ref", at: regularFile, overwrite: false) == true)
        var info = stat()
        #expect(lstat(regularFile.path, &info) == 0)
        #expect(info.st_mode & 0o777 == 0o600)

        // 2. Symlink at target file must be rejected even with overwrite: true, leaving target untouched.
        let victim = root.appending(path: "victim.txt")
        try Data("do-not-touch".utf8).write(to: victim)
        let symlinkDir = root.appending(path: "symlink-file", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: symlinkDir, withIntermediateDirectories: true)
        let symlinkFile = symlinkDir.appending(path: "SKILL.md")
        try FileManager.default.createSymbolicLink(at: symlinkFile, withDestinationURL: victim)
        #expect(throws: (any Error).self) {
            _ = try SkillInstaller.install("overwritten", at: symlinkFile, overwrite: true)
        }
        #expect(try String(contentsOf: victim, encoding: .utf8) == "do-not-touch")
        var linkInfo = stat()
        #expect(lstat(symlinkFile.path, &linkInfo) == 0)
        #expect(linkInfo.st_mode & S_IFMT == S_IFLNK)

        // 3. Symlinked parent directory must also be rejected.
        let outside = root.appending(path: "outside", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: outside, withIntermediateDirectories: true)
        let linkedParent = root.appending(path: "linked-parent", directoryHint: .isDirectory)
        try FileManager.default.createSymbolicLink(at: linkedParent, withDestinationURL: outside)
        #expect(throws: (any Error).self) {
            _ = try SkillInstaller.install("escaped", at: linkedParent.appending(path: "SKILL.md"), overwrite: true)
        }
        #expect(!FileManager.default.fileExists(atPath: outside.appending(path: "SKILL.md").path))
    }
}
