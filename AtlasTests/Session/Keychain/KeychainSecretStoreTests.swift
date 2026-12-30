//
//  KeychainSecretStoreTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Secrets as the app keeps them, in a keychain in memory.
@Suite("KeychainSecretStore")
struct KeychainSecretStoreTests {
    private let store = KeychainSecretStore(items: FakeKeychainPlace())

    @Test func missingSecretIsNil() throws {
        #expect(try store.secret(named: "translation.anthropic.apiKey") == nil)
    }

    @Test func savedSecretReadsBackAndNilRemovesIt() throws {
        try store.setSecret("sk-test-1", named: "key")
        #expect(try store.secret(named: "key") == "sk-test-1")
        try store.setSecret("sk-test-2", named: "key")
        #expect(try store.secret(named: "key") == "sk-test-2")
        try store.setSecret(nil, named: "key")
        #expect(try store.secret(named: "key") == nil)
    }

    /// "Delete Everything": also what hasn't moved yet.
    @Test func removingAllTakesBothPlaces() throws {
        let old = FakeKeychainPlace(["assistant": "one", "translation": "two"])
        let new = FakeKeychainPlace(["mcp": "three"])
        let store = KeychainSecretStore(items: MovingKeychainItems(from: old, to: new))
        #expect(try store.secret(named: "assistant") == "one")
        try store.removeAll()
        #expect(old.items.isEmpty)
        #expect(new.items.isEmpty)
    }
}
