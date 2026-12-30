//
//  AppStoreConnectTokenCacheTests.swift
//  AtlasTests
//

import CryptoKit
import Foundation
import Testing
@testable import Atlas

/// One token per key, sent until shortly before it runs out.
@Suite("AppStoreConnectTokenCache")
struct AppStoreConnectTokenCacheTests {
    private let cache = AppStoreConnectTokenCache()
    private let key = TestKeys.credentials()
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    private func token(_ credentials: AppStoreConnectCredentials? = nil, after seconds: TimeInterval = 0) throws -> String {
        try cache.token(for: credentials ?? key, at: start.addingTimeInterval(seconds)).value
    }

    @Test func theNextRequestSendsTheSameToken() throws {
        let first = try cache.token(for: key, at: start)
        let second = try cache.token(for: key, at: start.addingTimeInterval(9 * 60))
        #expect(first.isNew)
        #expect(!second.isNew)
        #expect(first.value == second.value)
    }

    @Test func aTokenIsSignedAgainWellBeforeItRunsOut() throws {
        let life = AppStoreConnectJWT.lifetime - AppStoreConnectTokenCache.margin
        #expect(life >= 10 * 60, "Long enough to be worth keeping")
        #expect(AppStoreConnectTokenCache.margin >= 60, "Room for a clock that's off")
        let first = try token()
        #expect(try token(after: life - 1) == first)
        #expect(try token(after: life) != first)
    }

    /// The Mac's clock was set back: the token would say it's from later.
    @Test func aTokenFromLaterIsntSent() throws {
        let first = try token()
        #expect(try token(after: -60) != first)
    }

    // MARK: - Never another key's

    @Test func twoKeysHaveTheirOwnTokens() throws {
        let other = TestKeys.credentials(keyID: "Q7MZ3K8PLA")
        let first = try token()
        let second = try token(other)
        #expect(first != second)
        #expect(try token() == first)
        #expect(try token(other) == second)
    }

    @Test func anotherPrivateKeyUnderTheSameIDSignsItsOwn() throws {
        let replaced = TestKeys.credentials()
        #expect(replaced.keyID == key.keyID)
        #expect(try token() != token(replaced))
    }

    @Test func anOwnKeyAndATeamKeyAreNotTheSame() throws {
        var own = key
        own.kind = .individual
        #expect(try token() != token(own))
        var elsewhere = key
        elsewhere.issuerID = "00000000-0000-0000-0000-000000000000"
        #expect(try token() != token(elsewhere))
    }

    @Test func theTeamsNameIsNotPartOfTheKey() throws {
        var renamed = key
        renamed.teamName = "Northpier Studio"
        #expect(try token() == token(renamed))
    }

    // MARK: - Refused

    @Test func aRefusedTokenIsForgotten() throws {
        let first = try token()
        cache.forget(first, of: key)
        #expect(try cache.token(for: key, at: start.addingTimeInterval(1)).isNew)
    }

    /// Two requests got a 401 for the same token: the second one's news is
    /// old, and the token signed meanwhile stays.
    @Test func forgettingAnOldTokenKeepsTheNewOne() throws {
        let first = try token()
        cache.forget(first, of: key)
        let second = try token(after: 1)
        cache.forget(first, of: key)
        #expect(try token(after: 2) == second)
    }

    @Test func aBrokenKeyThrowsAndKeepsNothing() throws {
        var broken = key
        broken.privateKeyPEM = "not a key"
        #expect(throws: AppStoreConnectError.invalidPrivateKey) { try cache.token(for: broken, at: start) }
        #expect(try cache.token(for: key, at: start).isNew)
    }

    @Test func manyAtOnceShareOneToken() async throws {
        let tokens = try await withThrowingTaskGroup(of: String.self) { [cache, key, start] group in
            for _ in 0..<50 {
                group.addTask { try cache.token(for: key, at: start).value }
            }
            return try await group.reduce(into: Set<String>()) { $0.insert($1) }
        }
        #expect(tokens.count == 1)
    }
}
