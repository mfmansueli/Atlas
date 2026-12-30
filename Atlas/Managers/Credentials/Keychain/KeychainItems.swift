//
//  KeychainItems.swift
//  Atlas
//

import Foundation
import Security

/// The generic-password items of one Keychain service, one per account
/// name, in one of the Mac's two keychains (TN3137): the file-based login
/// keychain, or the data protection keychain, which Apple recommends and
/// only a build with an application identifier can use
/// (`DataProtectionKeychain`). The file-based one can't return several
/// items' data in one query, so `entries()` lists the names and
/// `data(for:)` reads one item at a time.
struct KeychainItems: KeychainPlace {
    let service: String
    /// What Keychain Access shows for each item.
    var label: String
    var usesDataProtection = false

    func data(for account: String) throws -> Data? {
        var query = query(account: account)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = item as? Data else { throw KeychainError(status: status) }
        return data
    }

    func set(_ data: Data, for account: String, created: Date?) throws {
        let query = query(account: account)
        var status = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if status == errSecItemNotFound {
            var item = query
            item[kSecValueData as String] = data
            item[kSecAttrLabel as String] = label
            if let created { item[kSecAttrGeneric as String] = Self.generic(created) }
            // Only the data protection keychain heeds it. Atlas checks App
            // Store Connect in the background, also while the Mac is locked.
            if usesDataProtection { item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock }
            status = SecItemAdd(item as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw KeychainError(status: status) }
    }

    func delete(_ account: String) throws {
        let status = SecItemDelete(query(account: account) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw KeychainError(status: status) }
    }

    func entries() throws -> [KeychainEntry] {
        var query = query(account: nil)
        query[kSecReturnAttributes as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitAll

        var items: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &items)
        if status == errSecItemNotFound { return [] }
        guard status == errSecSuccess, let attributes = items as? [[String: Any]] else { throw KeychainError(status: status) }
        return attributes.compactMap { item in
            guard let account = item[kSecAttrAccount as String] as? String else { return nil }
            let created = (item[kSecAttrGeneric as String] as? Data).flatMap(Self.created) ?? item[kSecAttrCreationDate as String] as? Date
            return KeychainEntry(account: account, created: created ?? .distantPast)
        }
    }

    /// Without the key for the data protection keychain, a query is about
    /// the file-based one.
    private func query(account: String?) -> [String: Any] {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
        ]
        if let account { query[kSecAttrAccount as String] = account }
        if usesDataProtection { query[kSecUseDataProtectionKeychain as String] = true }
        return query
    }

    /// A moved item is new to its keychain: the day it was first saved
    /// goes with it, so keys stay in the order they were added.
    private static func generic(_ created: Date) -> Data {
        Data(String(created.timeIntervalSince1970).utf8)
    }

    private static func created(from generic: Data) -> Date? {
        String(bytes: generic, encoding: .utf8).flatMap(TimeInterval.init).map(Date.init(timeIntervalSince1970:))
    }
}
