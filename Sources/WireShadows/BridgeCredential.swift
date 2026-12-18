import Foundation
import StudioKit
import Security

// A failed read/write must never silently create a different live credential.
enum BridgeCredential {
    enum Failure: LocalizedError {
        case invalid, changed
        var errorDescription: String? {
            switch self {
            case .invalid: return "Bridge token must be an owned, regular private file containing 16–256 ASCII token characters. Existing data was preserved."
            case .changed: return "The saved bridge token changed. Reload it before rotating."
            }
        }
    }

    static func loadOrCreate(at path: URL) throws -> String {
        let file = try PrivateFile(path, create: true)
        return try file.locked(timeout: 2) {
            if let existing = try read(file) { return existing }
            return try replace(file)
        }
    }

    static func rotate(at path: URL, expected: String) throws -> String {
        let file = try PrivateFile(path, create: true)
        return try file.locked(timeout: 2) {
            guard try read(file) == expected else { throw Failure.changed }
            return try replace(file)
        }
    }

    private static func read(_ file: PrivateFile) throws -> String? {
        guard let data = try file.read(limit: 257, tightenPermissions: true) else { return nil }
        guard let raw = String(data: data, encoding: .utf8) else { throw Failure.invalid }
        let token = raw.trimmingCharacters(in: .newlines)
        guard (16...256).contains(token.utf8.count), token.utf8.allSatisfy({
            (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) || [45, 46, 95, 126].contains($0)
        }) else { throw Failure.invalid }
        return token
    }

    private static func replace(_ file: PrivateFile) throws -> String {
        var bytes = [UInt8](repeating: 0, count: 32)
        guard SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) == errSecSuccess else { throw Failure.invalid }
        let token = bytes.map { String(format: "%02x", $0) }.joined()
        try file.publish(Data((token + "\n").utf8))
        return token
    }
}
