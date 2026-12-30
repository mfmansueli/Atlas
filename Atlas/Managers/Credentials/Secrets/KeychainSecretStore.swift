//
//  KeychainSecretStore.swift
//  Atlas
//

import Foundation

/// Keeps each secret in its own Keychain item, named by its name.
struct KeychainSecretStore: SecretStore {
    private let items: any KeychainPlace

    /// Tests give a place of their own.
    init(items: any KeychainPlace = DataProtectionKeychain.place(
        service: "Atlas.Secrets", label: String(localized: "Atlas — API key", comment: "kind:section-title")
    )) {
        self.items = items
    }

    func secret(named name: String) throws -> String? {
        try items.data(for: name).flatMap { String(bytes: $0, encoding: .utf8) }
    }

    func setSecret(_ secret: String?, named name: String) throws {
        if let secret {
            try items.set(Data(secret.utf8), for: name)
        } else {
            try items.delete(name)
        }
    }

    func removeAll() throws {
        for name in try items.accounts() {
            try items.delete(name)
        }
    }
}
