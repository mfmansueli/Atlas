//
//  MovingKeychainItemsTests.swift
//  AtlasTests
//

import Foundation
import Security
import Testing
@testable import Atlas

/// Keys move once from the login keychain to the data protection keychain.
/// A `.p8` file downloads only once, so whatever fails on the way, the key
/// is still there and still read.
@Suite("Keychain · moving items")
struct MovingKeychainItemsTests {
    private let old = FakeKeychainPlace(["A": "key-a", "B": "key-b"])
    private let new = FakeKeychainPlace()

    private var moving: MovingKeychainItems { MovingKeychainItems(from: old, to: new) }

    private func read(_ account: String = "A") throws -> String? {
        try moving.data(for: account).flatMap { String(bytes: $0, encoding: .utf8) }
    }

    // MARK: - The move

    @Test func aReadMovesTheItemOnce() throws {
        #expect(try read() == "key-a")
        #expect(new.items == ["A": "key-a"])
        #expect(old.items == ["B": "key-b"], "Only the one that was read")
        #expect(try read() == "key-a")
        #expect(new.writes == 1)
    }

    /// Keys are listed oldest first, before and after.
    @Test func theDayItWasSavedGoesWithIt() throws {
        let saved = try #require(old.created("A"))
        _ = try read()
        #expect(new.created("A") == saved)
    }

    @Test func theNewPlaceIsReadFirst() throws {
        try new.set(Data("newer".utf8), for: "A")
        #expect(try read() == "newer")
        #expect(old.items["A"] == "key-a")
    }

    @Test func nothingAnywhereIsNoItem() throws {
        #expect(try read("C") == nil)
        #expect(new.writes == 0)
    }

    // MARK: - Failures on the way

    @Test func aCopyThatFailsLeavesTheOldOne() throws {
        new.fail([.write])
        #expect(try read() == "key-a")
        #expect(old.items["A"] == "key-a")
        #expect(new.items.isEmpty)
        new.work()
        #expect(try read() == "key-a")
        #expect(new.items["A"] == "key-a", "The next read tries again")
        #expect(old.items["A"] == nil)
    }

    @Test func aCopyThatReadsBackDifferentIsTakenAway() throws {
        new.damageWrites()
        #expect(try read() == "key-a")
        #expect(old.items["A"] == "key-a")
        #expect(new.items.isEmpty)
    }

    @Test func aCopyThatCantBeReadBackLeavesTheOldOne() throws {
        // The first read finds nothing; the one after the copy fails.
        new.fail([.read], afterWorking: 1)
        #expect(try read() == "key-a")
        #expect(old.items["A"] == "key-a")
    }

    @Test func anOldCopyThatStaysDoesntShowTwice() throws {
        old.fail([.delete])
        #expect(try read() == "key-a")
        #expect(old.items["A"] == "key-a")
        #expect(try moving.accounts() == ["A", "B"])
        #expect(try read() == "key-a")
    }

    /// Every call of either keychain failing, one at a time: once it works
    /// again the key reads back, whole.
    @Test(arguments: FakeKeychainPlace.Call.allCases, [0, 1])
    func noFailureLosesTheKey(call: FakeKeychainPlace.Call, working: Int) throws {
        for place in [old, new] {
            place.fail([call], afterWorking: working)
            _ = try? read()
            _ = try? moving.accounts()
            place.work()
            #expect(try read() == "key-a")
        }
        #expect(try read("B") == "key-b")
    }

    // MARK: - A keychain out of reach

    /// Without the entitlement everything goes on as before.
    @Test func aBuildThatCantUseTheNewOneKeepsTheOld() throws {
        new.fail(FakeKeychainPlace.Call.allCases, with: errSecMissingEntitlement)
        #expect(try read() == "key-a")
        #expect(try read("C") == nil)
        #expect(try moving.accounts() == ["A", "B"])
        try moving.set(Data("key-c".utf8), for: "C")
        #expect(try read("C") == "key-c")
        try moving.delete("C")
        #expect(old.items == ["A": "key-a", "B": "key-b"])
    }

    /// "No key" would send the person to connect again, with a key they may
    /// not be able to download a second time.
    @Test func notReachingItIsNotTheSameAsNoKey() throws {
        _ = try read()
        new.fail([.read])
        #expect(throws: KeychainError(status: errSecInteractionNotAllowed)) { try read() }
        #expect(try read("B") == "key-b", "Not moved yet, so still read")
        #expect(old.items["B"] == "key-b")
    }

    @Test func notListingItIsNotTheSameAsNoKeys() throws {
        new.fail([.list])
        #expect(try moving.accounts() == ["A", "B"])
        try old.delete("A")
        try old.delete("B")
        #expect(throws: KeychainError.self) { try moving.accounts() }
    }

    // MARK: - Saving and deleting

    @Test func savingGoesToTheNewPlaceOnly() throws {
        try moving.set(Data("changed".utf8), for: "A")
        #expect(new.items["A"] == "changed")
        #expect(old.items["A"] == nil)
        #expect(new.created("A") == Date(timeIntervalSince1970: 1_700_000_000))
        #expect(try read() == "changed")
    }

    @Test func savingFallsBackToTheOldPlace() throws {
        new.fail([.write])
        try moving.set(Data("changed".utf8), for: "A")
        #expect(old.items["A"] == "changed")
        #expect(try read() == "changed")
    }

    /// The new place has an older copy and doesn't take the change: that
    /// copy goes, so it isn't read instead.
    @Test func anOlderCopyIsntReadAfterAFailedSave() throws {
        _ = try read()
        new.fail([.write])
        try moving.set(Data("changed".utf8), for: "A")
        #expect(new.items["A"] == nil)
        #expect(try read() == "changed")
    }

    @Test func savingNowhereThrowsAndKeepsWhatWasThere() {
        new.fail([.write])
        old.fail([.write])
        #expect(throws: KeychainError.self) { try moving.set(Data("changed".utf8), for: "A") }
        #expect(old.items["A"] == "key-a")
    }

    @Test func deletingTakesItFromBoth() throws {
        old.fail([.delete])
        _ = try read()
        old.work()
        try moving.delete("A")
        #expect(old.items["A"] == nil)
        #expect(new.items["A"] == nil)
        #expect(try read() == nil, "It doesn't come back")
    }

    /// A key the person removed must not stay without them knowing.
    @Test func aCopyThatCantBeDeletedIsAnError() throws {
        _ = try read()
        new.fail([.delete])
        #expect(throws: KeychainError.self) { try moving.delete("A") }
        #expect(try read() == "key-a")
    }

    @Test func bothPlacesAreListedOldestFirst() throws {
        try new.set(Data("key-0".utf8), for: "0", created: Date(timeIntervalSince1970: 1_600_000_000))
        try new.set(Data("key-c".utf8), for: "C", created: Date(timeIntervalSince1970: 1_750_000_000))
        #expect(try moving.accounts() == ["0", "A", "B", "C"])
    }

    @Test func manyReadsAtOnceMoveItOnce() async throws {
        let moving = moving
        let found = try await withThrowingTaskGroup(of: Data?.self) { group in
            for _ in 0..<50 {
                group.addTask { try moving.data(for: "A") }
            }
            return try await group.reduce(into: []) { $0.append($1) }
        }
        #expect(found.count == 50)
        #expect(!found.contains(nil))
        #expect(new.writes == 1)
    }

    // MARK: - Which one this build uses

    /// The tests' host never touches the data protection keychain.
    @Test func theTestsHostKeepsTheLoginKeychain() {
        #expect(!DataProtectionKeychain.isAvailable)
        let place = DataProtectionKeychain.place(service: "AtlasTests", label: "")
        #expect((place as? KeychainItems)?.usesDataProtection == false)
    }
}
