//
//  FakeKeychainPlace.swift
//  AtlasTests
//

import Foundation
import Security
import Synchronization
@testable import Atlas

/// A keychain in memory that can be told to fail, so no test reads or
/// writes one of the Mac's.
final class FakeKeychainPlace: KeychainPlace {
    enum Call: CaseIterable {
        case read, write, delete, list
    }

    private struct State {
        var items: [String: (data: Data, created: Date)] = [:]
        var failures: [Call: OSStatus] = [:]
        /// How many of a call work before it fails; none without a number.
        var working: [Call: Int] = [:]
        var damagesWrites = false
        var writes = 0
    }

    private let state = Mutex(State())

    init(_ items: [String: String] = [:], created: Date = Date(timeIntervalSince1970: 1_700_000_000)) {
        state.withLock { $0.items = items.mapValues { (Data($0.utf8), created) } }
    }

    // MARK: - What a test sets and sees

    var items: [String: String] {
        state.withLock { $0.items.mapValues { String(bytes: $0.data, encoding: .utf8) ?? "" } }
    }

    var writes: Int { state.withLock { $0.writes } }

    func created(_ account: String) -> Date? {
        state.withLock { $0.items[account]?.created }
    }

    /// `calls` fail with `status` from now on, after `working` that don't.
    func fail(_ calls: [Call], with status: OSStatus = errSecInteractionNotAllowed, afterWorking working: Int = 0) {
        state.withLock { state in
            for call in calls {
                state.failures[call] = status
                state.working[call] = working
            }
        }
    }

    func work() {
        state.withLock { state in
            state.failures = [:]
            state.damagesWrites = false
        }
    }

    /// What's written reads back as something else.
    func damageWrites() {
        state.withLock { $0.damagesWrites = true }
    }

    // MARK: - KeychainPlace

    func data(for account: String) throws -> Data? {
        try run(.read) { $0.items[account]?.data }
    }

    func set(_ data: Data, for account: String, created: Date?) throws {
        try run(.write) { state in
            state.writes += 1
            let created = state.items[account]?.created ?? created ?? Date(timeIntervalSince1970: 1_800_000_000)
            state.items[account] = (state.damagesWrites ? Data(data.dropLast()) : data, created)
        }
    }

    func delete(_ account: String) throws {
        try run(.delete) { $0.items[account] = nil }
    }

    func entries() throws -> [KeychainEntry] {
        try run(.list) { $0.items.map { KeychainEntry(account: $0.key, created: $0.value.created) } }
    }

    private func run<Value: Sendable>(_ call: Call, _ body: (inout State) -> Value) throws -> Value {
        try state.withLock { state in
            if let status = state.failures[call] {
                let left = state.working[call] ?? 0
                guard left > 0 else { throw KeychainError(status: status) }
                state.working[call] = left - 1
            }
            return body(&state)
        }
    }
}
