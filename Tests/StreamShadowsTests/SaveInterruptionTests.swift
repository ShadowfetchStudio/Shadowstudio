import XCTest
import Darwin
@testable import StreamShadows

final class SaveInterruptionTests: XCTestCase {
    func testSaveImmediatelyAfterRecordingExchangeCannotReportAnotherFileAsTheTake() throws {
        try saveOverTake(moved: true)
        try saveOverTake(moved: false)
    }

    private func saveOverTake(moved: Bool) throws {
        let fm = FileManager.default
        let root = TestStorage.root.appending(path: "ss-committed-" + UUID().uuidString)
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: root) }
        let url = root.appending(path: "show.mkv")
        let stage = root.appending(path: ".streamshadows-\(UUID()).mkv")
        let backup = root.appending(path: "new take.mkv")
        let other = root.appending(path: "incoming.mkv")
        for (path, value) in [(url, "earlier"), (stage, "recording"), (other, "latest")] {
            try Data(value.utf8).write(to: path)
        }
        let selected = try RecordingDestination.selected(url, format: .mkv)
        XCTAssertThrowsError(try selected.finalize(staging: stage) { temp, final in
            let result = renamex_np(temp.path, final.path, UInt32(RENAME_SWAP))
            XCTAssertEqual(result, 0)
            if moved { XCTAssertEqual(rename(final.path, backup.path), 0) }
            XCTAssertEqual(rename(other.path, final.path), 0)
            return result
        }) { error in
            XCTAssertTrue(error is RecordingDestination.SaveConflict)
            XCTAssertTrue(error.localizedDescription.contains("show (previous).mkv"))
        }
        XCTAssertEqual(try Data(contentsOf: url), Data("latest".utf8))
        XCTAssertEqual(try Data(contentsOf: moved ? backup : stage), Data("recording".utf8))
        XCTAssertEqual(try Data(contentsOf: root.appending(path: "show (previous).mkv")), Data("earlier".utf8))
    }

    func testThirdSaveCannotBecomeTheInterruptedTake() throws {
        try attemptRecovery(moveFolder: false)
    }

    func testMovedFolderNeverSwapsUnrelatedFiles() throws {
        try attemptRecovery(moveFolder: true)
    }

    func testMovedFolderDoesNotPublishOrCleanUpAnUnrelatedTake() throws {
        for status in [0, 1] {
            let fm = FileManager.default
            let root = TestStorage.root.appending(path: "ss-move-\(UUID())")
            let folder = root.appending(path: "Takes")
            let moved = root.appending(path: "Moved")
            let output = folder.appending(path: "show.mkv")
            try fm.createDirectory(at: folder, withIntermediateDirectories: true)
            defer { try? fm.removeItem(at: root) }
            let encoder = root.appending(path: "writer")
            let script = """
            #!/bin/sh
            set -e
            for destination do :; done
            printf recording > "$destination"
            /bin/cat >/dev/null
            parent=${destination%/*}
            /bin/mv "$parent" "$parent/../Moved"
            /bin/mkdir "$parent"
            printf unrelated > "$destination"
            exit \(status)
            """
            try Data(script.utf8).write(to: encoder)
            try fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: encoder.path)
            let recorder = LocalRecorder()
            let finished = expectation(description: "Folder change reported")
            recorder.onFinished = { url, _, detail in
                XCTAssertNil(url)
                XCTAssertTrue(detail?.contains("original folder") == true)
                finished.fulfill()
            }
            try recorder.start(outputURL: output, format: .mkv, preset: .p720_30,
                               encoder: .softwareX264, customFFmpegPath: encoder.path)
            let stage = try XCTUnwrap(recorder.inProgressURL)
            recorder.stop()
            wait(for: [finished], timeout: 5)
            XCTAssertEqual(try Data(contentsOf: moved.appending(path: stage.lastPathComponent)), Data("recording".utf8))
            XCTAssertEqual(try Data(contentsOf: stage), Data("unrelated".utf8))
            XCTAssertFalse(fm.fileExists(atPath: output.path))
        }
    }

    private func attemptRecovery(moveFolder: Bool) throws {
        let fm = FileManager.default
        let root = TestStorage.root.appending(path: "ss-saves-" + UUID().uuidString)
        let folder = root.appending(path: "Takes")
        let moved = root.appending(path: "Moved")
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: root) }
        let file = folder.appending(path: "show.mkv")
        let staged = folder.appending(path: ".streamshadows-\(UUID()).mkv")
        let previous = folder.appending(path: "unrelated.mkv")
        let takeBackup = folder.appending(path: "previous.mkv")
        let incoming = folder.appending(path: "incoming.mkv")
        let occupied = folder.appending(path: "show (previous).mkv")
        let link = folder.appending(path: "show (previous) 2.mkv")
        try fm.createSymbolicLink(at: link, withDestinationURL: folder.appending(path: "missing"))
        for (path, body) in [(file, "approved"), (staged, "take"), (previous, "other"),
                             (incoming, "most recent"), (occupied, "existing copy")] {
            try Data(body.utf8).write(to: path)
        }
        let destination = try RecordingDestination.selected(file, format: .mkv)
        // Two other writers land on either side of the exchange. The latter
        // keeps a copy of the take it displaced. The directory may be moved too.
        XCTAssertThrowsError(try destination.finalize(staging: staged) { stage, final in
            XCTAssertEqual(rename(previous.path, final.path), 0)
            let status = renamex_np(stage.path, final.path, UInt32(RENAME_SWAP))
            XCTAssertEqual(status, 0)
            XCTAssertEqual(rename(final.path, takeBackup.path), 0)
            XCTAssertEqual(rename(incoming.path, final.path), 0)
            if moveFolder {
                do {
                    try fm.moveItem(at: folder, to: moved)
                    try fm.createDirectory(at: folder, withIntermediateDirectories: false)
                    try Data("new folder".utf8).write(to: file)
                    try Data("unrelated file".utf8).write(to: staged)
                } catch { XCTFail(error.localizedDescription) }
            }
            return status
        }) { error in
            XCTAssertTrue(error is RecordingDestination.SaveConflict)
            XCTAssertTrue(error.localizedDescription.contains("show.mkv"))
        }
        if moveFolder {
            XCTAssertEqual(try String(contentsOf: file, encoding: .utf8), "new folder")
            XCTAssertEqual(try String(contentsOf: staged, encoding: .utf8), "unrelated file")
        }
        let saved = moveFolder ? moved : folder
        func read(_ name: String) throws -> String { try String(contentsOf: saved.appending(path: name), encoding: .utf8) }
        XCTAssertEqual(try read("show.mkv"), "most recent")
        XCTAssertEqual(try read("previous.mkv"), "take")
        XCTAssertEqual(try read("show (previous).mkv"), "existing copy")
        let second = saved.appending(path: "show (previous) 2.mkv")
        XCTAssertTrue(try fm.destinationOfSymbolicLink(atPath: second.path).hasSuffix("/missing"))
        XCTAssertFalse(fm.fileExists(atPath: saved.appending(path: staged.lastPathComponent).path),
                       "A competing edit must never be presented as an interrupted recording")
        XCTAssertEqual(try read("show (previous) 3.mkv"), "other")
    }
}
