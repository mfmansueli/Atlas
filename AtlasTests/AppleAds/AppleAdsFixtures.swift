//
//  AppleAdsFixtures.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// Made-up IDs and a key made for each test: nothing here opens anything.
enum AppleAdsFixtures {
    static let ids = AppleAdsIDs(clientID: "SEARCHADS.client", teamID: "SEARCHADS.team", keyID: "key-1")

    static func credentials(_ key: AppleAdsKey = AppleAdsKey()) -> AppleAdsCredentials {
        AppleAdsCredentials(ids: ids, key: key)
    }

    static func connection(_ account: AppleAdsAccount = FakeAppleAdsService.account) -> AppleAdsConnection {
        AppleAdsConnection(credentials: credentials(), account: account)
    }

    /// A store that starts connected, its secrets in memory.
    @MainActor
    static func connectedStore(_ service: any AppleAdsService, secrets: InMemorySecretStore = InMemorySecretStore()) throws -> AppleAdsStore {
        try AppleAdsVault(secrets: secrets).save(connection())
        let store = AppleAdsStore(secrets: secrets, service: service)
        store.load()
        return store
    }
}
