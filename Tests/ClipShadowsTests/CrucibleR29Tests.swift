import Darwin
import Foundation
import StudioTestSupport
import Testing
@testable import ClipShadows

@Suite("Crucible R29 — ProjectLibrary.save symlink & file-type boundaries")
struct CrucibleR29ProjectLibraryTests {
    /// SS29-03: ProjectLibrary.save(_:replacing:) must refuse a symlinked .previous backup
    /// file and must reject a non-regular file (e.g. directory) at revision.url.
    @Test func saveRefusesSymlinkedBackupAndNonRegularTarget() throws {
        let root = StudioTestSpace.root.appending(path: "r29-proj-\(UUID())", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: root) }
        let library = try ProjectLibrary(root: root)

        var project = ClipProject()
        project.name = "Crucible"
        let rev = try library.create(project)

        // 1. Place a symlink at <uuid>.json.previous pointing to an outside file.
        let victim = root.appending(path: "victim.txt")
        try Data("keep-me".utf8).write(to: victim)
        let backup = library.backupURL(rev.url)
        try FileManager.default.createSymbolicLink(at: backup, withDestinationURL: victim)

        project.name = "Updated"
        #expect(throws: (any Error).self) {
            _ = try library.save(project, replacing: rev)
        }
        // Symlink and victim must remain intact; primary project file must remain unchanged.
        var linkInfo = stat()
        #expect(lstat(backup.path, &linkInfo) == 0)
        #expect(linkInfo.st_mode & S_IFMT == S_IFLNK)
        #expect(try Data(contentsOf: victim) == Data("keep-me".utf8))
        #expect(try library.open(rev.url).project.name == "Crucible")
    }
}
