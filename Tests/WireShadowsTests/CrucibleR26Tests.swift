import Foundation
import Security
import Testing
@testable import WireShadows

@Suite struct CrucibleR26Tests {
    @Test func wireKeychainUsesThisDeviceOnlyOnAddAndUpdate() throws {
        var addedAccessible: CFString?
        var updatedAccessible: CFString?
        var stored: Data?

        let ops = Keychain.Operations(
            update: { _, attrs in
                guard stored != nil else { return errSecItemNotFound }
                let map = attrs as NSDictionary
                updatedAccessible = map[kSecAttrAccessible as String] as! CFString?
                stored = map[kSecValueData as String] as? Data
                return errSecSuccess
            },
            add: { dict in
                let map = dict as NSDictionary
                addedAccessible = map[kSecAttrAccessible as String] as! CFString?
                stored = map[kSecValueData as String] as? Data
                return errSecSuccess
            },
            delete: { _ in
                stored = nil
                return errSecSuccess
            },
            read: { _ in
                guard let stored else { return (errSecItemNotFound, nil) }
                return (errSecSuccess, stored)
            }
        )

        try Keychain.set("secret-1", account: "test-acct", using: ops)
        #expect(addedAccessible == kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly)

        try Keychain.set("secret-2", account: "test-acct", using: ops)
        #expect(updatedAccessible == kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly)
    }

    @Test func openClawPortOpenRejectsNonLoopbackAndDisallowedSchemes() {
        #expect(OpenClawClient.isAllowedProbeTarget("http://127.0.0.1:18789") == true)
        #expect(OpenClawClient.isAllowedProbeTarget("ws://localhost:18789") == true)
        #expect(OpenClawClient.isAllowedProbeTarget("wss://[::1]:443") == true)
        #expect(OpenClawClient.isAllowedProbeTarget("ftp://127.0.0.1:18789") == false)
        #expect(OpenClawClient.isAllowedProbeTarget("http://169.254.169.254:80") == false)
        #expect(OpenClawClient.isAllowedProbeTarget("wss://example.com:443") == false)
    }
}
