import StudioTestSupport
import Foundation
import Testing
@testable import WireShadows

/// Synthetic, temporary credentials only. No client or network is involved.
struct CredentialFileTests {
    private func withPath(_ test: (URL) throws -> Void) throws {
        let dir = StudioTestSpace.root.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: dir) }
        try test(dir.appending(path: "fixture.token"))
    }

    @Test func storedSecretRemainsStableAndStaleRotationIsRefused() throws {
        try withPath { path in
            let first = try BridgeCredential.loadOrCreate(at: path)
            #expect(first.count == 64)
            #expect(try BridgeCredential.loadOrCreate(at: path) == first)
            try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: path.path)
            #expect(try BridgeCredential.loadOrCreate(at: path) == first)
            let mode = try FileManager.default.attributesOfItem(atPath: path.path)[.posixPermissions] as? Int
            #expect(mode == 0o600)
            let second = try BridgeCredential.rotate(at: path, expected: first)
            #expect(first != second)
            #expect(throws: (any Error).self) { _ = try BridgeCredential.rotate(at: path, expected: first) }
            #expect(try BridgeCredential.loadOrCreate(at: path) == second)
        }
    }

    @Test(arguments: [false, true])
    func linksAtEitherNameDoNotExposeOrChangeTheTarget(lock: Bool) throws {
        try withPath { path in
            let other = path.deletingLastPathComponent().appending(path: "unrelated")
            let bytes = Data(String(repeating: "Z", count: 32).utf8)
            try bytes.write(to: other)
            let manager = FileManager.default
            try manager.setAttributes([.posixPermissions: 0o644], ofItemAtPath: other.path)
            let name = lock ? path.appendingPathExtension("lock") : path
            try manager.createSymbolicLink(at: name, withDestinationURL: other)
            #expect(throws: (any Error).self) { _ = try BridgeCredential.loadOrCreate(at: path) }
            try manager.removeItem(at: name)
            try manager.linkItem(at: other, to: name)
            #expect(throws: (any Error).self) { _ = try BridgeCredential.loadOrCreate(at: path) }
            #expect(try Data(contentsOf: other) == bytes)
            let mode = try manager.attributesOfItem(atPath: other.path)[.posixPermissions] as? Int
            #expect(mode == 0o644)
        }
    }

    @Test(arguments: [Data(), Data([255, 254]), Data(repeating: 90, count: 258)])
    func damagedCredentialsStayIntact(bytes: Data) throws {
        try withPath { path in
            try bytes.write(to: path)
            #expect(throws: (any Error).self) { _ = try BridgeCredential.loadOrCreate(at: path) }
            #expect(try Data(contentsOf: path) == bytes)
        }
    }
}
