//
//  MovingKeychainItems.swift
//  Atlas
//

import Foundation
import Security
import Synchronization

/// A Keychain service whose items move once from the file-based login
/// keychain (`old`) to the data protection keychain (`new`), each the first
/// time it's read or saved.
///
/// A key's `.p8` file downloads only once, so nothing here may lose one: an
/// item is copied, read back and compared, and only then is the old one
/// deleted. Whatever fails on the way leaves the old one in use, and the
/// next read tries again. Nothing is logged.
struct MovingKeychainItems: KeychainPlace {
    private let old: any KeychainPlace
    private let new: any KeychainPlace

    /// One at a time: a read between another's copy and delete would find
    /// the item in neither place.
    private static let turn = Mutex(())

    init(from old: any KeychainPlace, to new: any KeychainPlace) {
        self.old = old
        self.new = new
    }

    func data(for account: String) throws -> Data? {
        try Self.turn.withLock { _ in
            let failure: (any Error)?
            do {
                if let data = try new.data(for: account) { return data }
                failure = nil
            } catch {
                failure = error
            }
            if let data = try old.data(for: account) {
                if failure == nil { move(data, for: account) }
                return data
            }
            // It may be in the new place, out of reach: not the same as
            // not being there.
            if let failure, !Self.isUnavailable(failure) { throw failure }
            // Another Atlas may have moved it between the two reads.
            return failure == nil ? try new.data(for: account) : nil
        }
    }

    /// Into the new place, then the old copy goes. When the new one doesn't
    /// take it, it's kept where it was before.
    func set(_ data: Data, for account: String, created: Date?) throws {
        try Self.turn.withLock { _ in
            do {
                try copy(data, for: account, created: created ?? firstSaved(account))
            } catch {
                try old.set(data, for: account, created: created)
                // An older copy there would be read first.
                try? new.delete(account)
                if let left = try? new.data(for: account), left != data { throw error }
                return
            }
            try? old.delete(account)
        }
    }

    /// From both places, the old one first: when one fails, the item is
    /// still there to read and to delete again.
    func delete(_ account: String) throws {
        try Self.turn.withLock { _ in
            try old.delete(account)
            do {
                try new.delete(account)
            } catch where Self.isUnavailable(error) {}
        }
    }

    func entries() throws -> [KeychainEntry] {
        try Self.turn.withLock { _ in
            let left = try old.entries()
            do {
                let moved = try new.entries()
                let accounts = Set(moved.map(\.account))
                return moved + left.filter { !accounts.contains($0.account) }
            } catch {
                // What didn't move yet still works.
                if left.isEmpty, !Self.isUnavailable(error) { throw error }
                return left
            }
        }
    }

    /// Copies an item read from the old place; the old copy goes only when
    /// the new one reads back the same.
    private func move(_ data: Data, for account: String) {
        do {
            try copy(data, for: account, created: firstSaved(account))
        } catch {
            try? new.delete(account)
            return
        }
        try? old.delete(account)
    }

    private func copy(_ data: Data, for account: String, created: Date?) throws {
        try new.set(data, for: account, created: created)
        guard try new.data(for: account) == data else { throw KeychainError(status: errSecDecode) }
    }

    private func firstSaved(_ account: String) -> Date? {
        (try? old.entries())?.first { $0.account == account }?.created
    }

    /// This build can't use the new place at all.
    private static func isUnavailable(_ error: any Error) -> Bool {
        (error as? KeychainError)?.status == errSecMissingEntitlement
    }
}
