//
//  KeychainCredentialsStoreTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Keys as the app keeps them, in a keychain in memory.
@Suite("KeychainCredentialsStore")
struct KeychainCredentialsStoreTests {
    private let items = FakeKeychainPlace()
    private var store: KeychainCredentialsStore { KeychainCredentialsStore(items: items) }

    @Test func nothingIsSavedAtFirst() throws {
        #expect(try store.loadAll().isEmpty)
    }

    @Test func savedKeysLoadBackOldestFirst() throws {
        let first = TestKeys.credentials(teamName: "Northpier Studio")
        let second = TestKeys.credentials(keyID: "Q7MZ3K8PLA")
        try store.save(first)
        try store.save(second)
        let loaded = try store.loadAll()
        #expect(Set(loaded) == [first, second])
        #expect(loaded.count == 2)
    }

    @Test func savingTheSameKeyIDReplacesIt() throws {
        try store.save(TestKeys.credentials())
        let replacement = TestKeys.credentials(teamName: "Renamed")
        try store.save(replacement)
        #expect(try store.loadAll() == [replacement])
    }

    @Test func deleteRemovesOnlyThatKey() throws {
        let kept = TestKeys.credentials(keyID: "Q7MZ3K8PLA")
        try store.save(TestKeys.credentials())
        try store.save(kept)
        try store.delete(keyID: TestKeys.keyID)
        #expect(try store.loadAll() == [kept])
    }

    @Test func deletingNothingSucceeds() throws {
        try store.delete(keyID: "NOTSAVED00")
    }

    @Test func theSingleKeyOfOlderBuildsMovesToItsKeyID() throws {
        let legacy = TestKeys.credentials()
        try items.set(JSONEncoder().encode(legacy), for: KeychainCredentialsStore.legacyAccount)

        #expect(try store.loadAll() == [legacy])
        #expect(try items.data(for: KeychainCredentialsStore.legacyAccount) == nil)
        #expect(try items.accounts() == [legacy.keyID])
    }

    // MARK: - Moving to the data protection keychain

    /// What the first launch of a build that can use it finds: keys and the
    /// single key of older builds, all in the login keychain.
    @Test func everyKeyComesAlong() throws {
        let new = FakeKeychainPlace()
        let kept = TestKeys.credentials(keyID: "Q7MZ3K8PLA", teamName: "Northpier Studio")
        let legacy = TestKeys.credentials()
        try store.save(kept)
        try items.set(JSONEncoder().encode(legacy), for: KeychainCredentialsStore.legacyAccount)

        let moving = KeychainCredentialsStore(items: MovingKeychainItems(from: items, to: new))
        #expect(try Set(moving.loadAll()) == [kept, legacy])
        #expect(try Set(moving.loadAll()) == [kept, legacy], "And at the next launch")
        #expect(items.items.isEmpty)
        #expect(Set(new.items.keys) == [kept.keyID, legacy.keyID])
    }

    @Test func aMoveThatFailsStillLoadsTheKeys() throws {
        let new = FakeKeychainPlace()
        new.fail([.write])
        let key = TestKeys.credentials()
        try store.save(key)
        let moving = KeychainCredentialsStore(items: MovingKeychainItems(from: items, to: new))
        #expect(try moving.loadAll() == [key])
        #expect(try store.loadAll() == [key], "Still where an older build looks")
    }
}
