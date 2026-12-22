import AppKit
import StudioTestSupport
import Testing
@testable import VideoShadowsCore
@testable import VideoShadowsUI

/// SS-065: a preview goes from a server on this Mac, through the real engine, to an image the app can draw.
@MainActor @Suite("Import previews", .serialized)
struct ImportPreviewTests {
    @Test func aPreviewArrivesWholeAndDecodes() async throws {
        let home = try LibraryRestoreTests.Home(), restores = LibraryRestoreTests()
        defer { try? FileManager.default.removeItem(at: home.root) }
        let site = home.root.appending(path: "site")
        try FileManager.default.createDirectory(at: site, withIntermediateDirectories: true)
        let png = try Self.noise(width: 320, height: 180)
        #expect(png.count > 50_000)
        try png.write(to: site.appending(path: "preview.png"))

        let server = Process(), output = Pipe()
        server.executableURL = LibraryRestoreTests.Home.python
        server.arguments = ["-u", "-c", """
            import functools, http.server, sys
            handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=sys.argv[1])
            server = http.server.HTTPServer(("127.0.0.1", 0), handler)
            print(server.server_port)
            server.serve_forever()
            """, site.path]
        server.standardOutput = output
        server.standardError = FileHandle.nullDevice
        try server.run()
        defer { server.terminate() }
        let port = try #require(Int(String(decoding: output.fileHandleForReading.availableData, as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)))

        try home.library(home.live, item: "clip", preview: "http://127.0.0.1:\(port)/preview.png")
        let model = AppModel(engine: home.client())
        await model.start()
        #expect(await restores.settle { model.jobs.count == 1 })
        let image = await model.thumbnail(for: try #require(model.jobs.first?.id))
        let decoded = image?.representations.first as? NSBitmapImageRep
        #expect(decoded?.pixelsWide == 320 && decoded?.pixelsHigh == 180)
        let original = try #require(NSBitmapImageRep(data: png))
        #expect(decoded?.colorAt(x: 319, y: 179) == original.colorAt(x: 319, y: 179))
        await model.shutdown()
    }

    static func noise(width: Int, height: Int) throws -> Data {
        let rep = try #require(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8,
            samplesPerPixel: 3, hasAlpha: false, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: width * 3, bitsPerPixel: 24))
        let bytes = try #require(rep.bitmapData)
        for index in 0..<(width * height * 3) { bytes[index] = .random(in: 0...255) }
        return try #require(rep.representation(using: .png, properties: [:]))
    }
}
