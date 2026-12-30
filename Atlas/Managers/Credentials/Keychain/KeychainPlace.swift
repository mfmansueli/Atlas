//
//  KeychainPlace.swift
//  Atlas
//

import Foundation

/// Where the items of one Keychain service are kept, one per account name:
/// a Mac's file-based or data protection keychain (`KeychainItems`), both
/// while items move (`MovingKeychainItems`), or a test's own.
protocol KeychainPlace: Sendable {
    /// nil when there's no such item.
    func data(for account: String) throws -> Data?
    /// Adds the item, or replaces its data when it's already there.
    /// `created` is kept with a new one; nil means now.
    func set(_ data: Data, for account: String, created: Date?) throws
    /// Deleting an item that isn't there succeeds.
    func delete(_ account: String) throws
    /// Every item in the service, in no order.
    func entries() throws -> [KeychainEntry]
}

extension KeychainPlace {
    func set(_ data: Data, for account: String) throws {
        try set(data, for: account, created: nil)
    }

    /// Every account name in the service, oldest item first.
    func accounts() throws -> [String] {
        try entries()
            // Creation dates only have whole seconds; the name breaks ties.
            .sorted { ($0.created, $0.account) < ($1.created, $1.account) }
            .map(\.account)
    }
}
