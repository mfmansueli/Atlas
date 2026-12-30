//
//  AppleAdsVault.swift
//  Atlas
//

import Foundation

/// Where the Apple Ads connection is kept: the Keychain, through the app's
/// `SecretStore`, so Remove All Keys and Data… takes it with the rest. The
/// key of a sheet that's still open waits under a name of its own: the
/// person pastes its public half in a browser, and closing the sheet
/// meanwhile mustn't make that half useless.
struct AppleAdsVault {
    static let connectionName = "appleAds.connection"
    static let keyName = "appleAds.privateKey"
    static let pendingKeyName = "appleAds.pendingKey"

    let secrets: any SecretStore

    /// The saved connection; nil without one, or when half of it is gone.
    func connection() -> AppleAdsConnection? {
        guard let json = try? secrets.secret(named: Self.connectionName),
              let saved = try? JSONDecoder().decode(Saved.self, from: Data(json.utf8)),
              let key = (try? secrets.secret(named: Self.keyName)).flatMap(\.self).flatMap(AppleAdsKey.init(privatePEM:))
        else { return nil }
        return AppleAdsConnection(credentials: AppleAdsCredentials(ids: saved.ids, key: key), account: saved.account)
    }

    /// Saves a connection that worked. Its key isn't waiting any more.
    func save(_ connection: AppleAdsConnection) throws {
        let json = try JSONEncoder().encode(Saved(ids: connection.credentials.ids, account: connection.account))
        try secrets.setSecret(connection.credentials.key.privatePEM, named: Self.keyName)
        try secrets.setSecret(String(bytes: json, encoding: .utf8), named: Self.connectionName)
        try secrets.setSecret(nil, named: Self.pendingKeyName)
    }

    /// The key the open sheet offers: the one made before, or a new one.
    func pendingKey() throws -> AppleAdsKey {
        if let pem = try secrets.secret(named: Self.pendingKeyName), let key = AppleAdsKey(privatePEM: pem) { return key }
        let key = AppleAdsKey()
        try secrets.setSecret(key.privatePEM, named: Self.pendingKeyName)
        return key
    }

    func removeAll() throws {
        for name in [Self.connectionName, Self.keyName, Self.pendingKeyName] {
            try secrets.setSecret(nil, named: name)
        }
    }

    private struct Saved: Codable {
        var ids: AppleAdsIDs
        var account: AppleAdsAccount
    }
}
