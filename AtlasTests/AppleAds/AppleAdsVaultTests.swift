//
//  AppleAdsVaultTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The connection in the app's secrets, always in memory here.
@Suite("AppleAdsVault")
struct AppleAdsVaultTests {
    private let secrets = InMemorySecretStore()
    private var vault: AppleAdsVault { AppleAdsVault(secrets: secrets) }

    @Test func aSavedConnectionComesBack() throws {
        let connection = AppleAdsFixtures.connection()
        #expect(vault.connection() == nil)
        try vault.save(connection)
        #expect(vault.connection() == connection)
        let saved = try #require(try secrets.secret(named: AppleAdsVault.connectionName))
        #expect(!saved.contains("PRIVATE KEY"), "The key is a secret of its own")
    }

    @Test func halfAConnectionIsNone() throws {
        try vault.save(AppleAdsFixtures.connection())
        try secrets.setSecret(nil, named: AppleAdsVault.keyName)
        #expect(vault.connection() == nil)
    }

    /// The person pastes the public half in a browser: the sheet has to
    /// offer the same one when it's opened again.
    @Test func theWaitingKeyStaysTheSameUntilItsSaved() throws {
        let key = try vault.pendingKey()
        #expect(try vault.pendingKey() == key)
        try vault.save(AppleAdsConnection(credentials: AppleAdsFixtures.credentials(key), account: FakeAppleAdsService.account))
        #expect(try secrets.secret(named: AppleAdsVault.pendingKeyName) == nil)
        #expect(try vault.pendingKey() != key, "Changing the connection makes a new pair")
    }

    @Test func removingLeavesNothing() throws {
        try vault.save(AppleAdsFixtures.connection())
        _ = try vault.pendingKey()
        try vault.removeAll()
        for name in [AppleAdsVault.connectionName, AppleAdsVault.keyName, AppleAdsVault.pendingKeyName] {
            #expect(try secrets.secret(named: name) == nil, "\(name)")
        }
    }

    /// Remove All Keys and Data… empties the store the vault is in.
    @Test func removeAllKeysAndDataTakesIt() throws {
        try vault.save(AppleAdsFixtures.connection())
        _ = try vault.pendingKey()
        try secrets.removeAll()
        #expect(vault.connection() == nil)
        #expect(try secrets.secret(named: AppleAdsVault.pendingKeyName) == nil)
    }
}
