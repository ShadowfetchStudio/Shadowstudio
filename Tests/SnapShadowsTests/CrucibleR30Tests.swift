import Foundation
import StudioTestSupport
import XCTest
@testable import SnapShadows

final class CrucibleR30Tests: XCTestCase {
    /// SS30-02: MediaStore.adopt must reject non-media/empty extensions and normalize
    /// uppercase media extensions so staged names remain valid and no arbitrary files
    /// are published with CaptureTag.
    func testAdoptRejectsUnsupportedExtensionAndNormalizesUppercaseExtension() async throws {
        let root = StudioTestSpace.root.appendingPathComponent("ss30-02-\(UUID().uuidString)", isDirectory: true)
        let sourceDir = root.appendingPathComponent("src", isDirectory: true)
        let destDir = root.appendingPathComponent("dest", isDirectory: true)
        try FileManager.default.createDirectory(at: sourceDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: destDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let store = MediaStore()

        // 1. Non-media extension must be rejected (not copied & tagged as a capture).
        let bogus = sourceDir.appendingPathComponent("notes.txt")
        try Data("not an image".utf8).write(to: bogus)
        let bogusMedia = CapturedMedia(url: bogus, pixels: PixelSize(width: 10, height: 10), byteCount: 12, movie: nil)
        do {
            _ = try await store.adopt(bogusMedia, into: destDir)
            XCTFail("Expected MediaStore.adopt to reject unsupported .txt extension")
        } catch {
            // Expected rejection
        }

        // 2. Empty extension must be rejected (must not publish trailing-dot filename).
        let noExt = sourceDir.appendingPathComponent("extensionless")
        try Data("raw".utf8).write(to: noExt)
        let noExtMedia = CapturedMedia(url: noExt, pixels: PixelSize(width: 10, height: 10), byteCount: 3, movie: nil)
        do {
            _ = try await store.adopt(noExtMedia, into: destDir)
            XCTFail("Expected MediaStore.adopt to reject empty extension")
        } catch {
            // Expected rejection
        }

        // 3. Uppercase .PNG must normalize to lowercase .png so staged & published files are recognized.
        let upper = sourceDir.appendingPathComponent("Capture.PNG")
        try Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]).write(to: upper)
        let upperMedia = CapturedMedia(url: upper, pixels: PixelSize(width: 10, height: 10), byteCount: 8, movie: nil)
        let adopted = try await store.adopt(upperMedia, into: destDir)
        XCTAssertEqual(adopted.url.pathExtension, "png")
        XCTAssertTrue(StagedFile.isStagedName("SnapShadows-\(UUID().uuidString).partial.PNG"))
    }
}
