//
//  AppleAdsStoreTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Connecting, reading scores and disconnecting, over a fake Apple Ads and
/// secrets in memory.
@MainActor
@Suite("AppleAdsStore")
struct AppleAdsStoreTests {
    private let service = FakeAppleAdsService(scores: ["weather": 90, "mood": 47, "diary": 58])
    private let secrets = InMemorySecretStore()

    private func problem(of store: AppleAdsStore) async -> AppleAdsError? {
        do throws(AppleAdsError) {
            try await store.connect(AppleAdsFixtures.ids)
            return nil
        } catch {
            return error
        }
    }

    // MARK: - Connecting

    @Test func connectingSavesTheKeyWhosePublicHalfWasCopied() async throws {
        let store = AppleAdsStore(secrets: secrets, service: service)
        let copied = try store.publicKey()
        #expect(try store.publicKey() == copied)
        #expect(await problem(of: store) == nil)
        #expect(store.connection?.credentials.key.publicPEM == copied)
        #expect(store.connection?.account == FakeAppleAdsService.account)
        #expect(await service.asked.map(\.words) == [[AppleAdsStore.trialWord]], "One real question before it says Connected")

        let next = AppleAdsStore(secrets: secrets, service: service)
        #expect(!next.isConnected)
        next.load()
        #expect(next.connection == store.connection)
    }

    @Test func anAccountThatMayNotReadIsSkippedForOneThatMay() async {
        await service.set(accounts: .success([AppleAdsAccount(id: 1, name: "One"), AppleAdsAccount(id: 2, name: "Two")]))
        await service.set(problem: .notAllowed(details: "HTTP 403"), for: 1)
        let store = AppleAdsStore(secrets: secrets, service: service)
        #expect(await problem(of: store) == nil)
        #expect(store.connection?.account.name == "Two")
    }

    @Test func aRefusalConnectsNothingAndKeepsWhatWorked() async throws {
        let store = try AppleAdsFixtures.connectedStore(service, secrets: secrets)
        let working = store.connection
        await service.set(accounts: .failure(.refused(details: "HTTP 400")))
        #expect(await problem(of: store) == .refused(details: "HTTP 400"))
        await service.set(accounts: .success([]))
        #expect(await problem(of: store) == .noAccount)
        await service.set(accounts: .success([FakeAppleAdsService.account]))
        await service.set(problem: .notAllowed(details: nil))
        #expect(await problem(of: store) == .notAllowed(details: nil))
        #expect(store.connection == working)
        #expect(AppleAdsVault(secrets: secrets).connection() == working)
    }

    @Test func disconnectingForgetsEverything() async throws {
        let store = try AppleAdsFixtures.connectedStore(service, secrets: secrets)
        try await store.read(["mood"], in: "US")
        store.disconnect()
        #expect(!store.isConnected)
        #expect(store.score(of: "mood", in: "US") == .unread)
        #expect(store.month(in: "US") == nil)
        #expect(AppleAdsVault(secrets: secrets).connection() == nil)
    }

    /// A locked Keychain isn't Apple Ads' refusal, and a key it didn't
    /// delete isn't gone.
    @Test func aLockedKeychainIsSaid() async throws {
        let locked = AppleAdsStore(secrets: RefusingSecretStore(), service: service)
        #expect(throws: AppleAdsError.self) { try locked.publicKey() }
        guard case .keychain = await problem(of: locked) else {
            Issue.record("It says the Keychain is the problem")
            return
        }
        #expect(await service.asked.isEmpty, "No key, nothing to ask with")

        _ = try AppleAdsFixtures.connectedStore(service, secrets: secrets)
        let connected = AppleAdsStore(secrets: RefusingSecretStore(having: secrets), service: service)
        connected.load()
        connected.disconnect()
        #expect(connected.isConnected)
        #expect(connected.problem?.needsNewConnection == false)
    }

    // MARK: - Popularity

    @Test func aWordIsAskedForOnce() async throws {
        let store = try AppleAdsFixtures.connectedStore(service)
        #expect(store.score(of: "mood", in: "US") == .unread)
        try await store.read(["Mood", "self care"], in: "us")
        #expect(store.score(of: "mood", in: "US") == .value(47))
        #expect(store.score(of: "Self care", in: "US") == .none, "Asked, and Apple has none")
        #expect(store.score(of: "mood", in: "GB") == .unread)
        #expect(store.month(in: "US") == AppleAdsMonth(year: 2026, month: 11))
        try await store.read(["mood", "diary"], in: "US")
        #expect(await service.asked.map(\.words) == [["mood", "self care"], ["diary"]])
        #expect(store.score(of: "diary", in: "US") == .value(58))
    }

    @Test func aNewerMonthReplacesTheOlderScores() async throws {
        let store = try AppleAdsFixtures.connectedStore(service)
        try await store.read(["mood"], in: "US")
        await service.set(scores: ["mood": 50, "diary": 61], month: AppleAdsMonth(year: 2026, month: 12))
        try await store.read(["diary"], in: "US")
        #expect(store.score(of: "diary", in: "US") == .value(61))
        #expect(store.score(of: "mood", in: "US") == .unread, "November's score isn't December's")
    }

    @Test func aRefusedKeyIsAProblemAndATemporaryErrorIsnt() async throws {
        let store = try AppleAdsFixtures.connectedStore(service)
        await service.set(problem: .offline(details: nil))
        await #expect(throws: AppleAdsError.offline(details: nil)) { try await store.read(["mood"], in: "US") }
        #expect(store.problem == nil)
        await service.set(problem: .refused(details: "HTTP 401"))
        await #expect(throws: AppleAdsError.refused(details: "HTTP 401")) { try await store.read(["mood"], in: "US") }
        #expect(store.problem == .refused(details: "HTTP 401"))
        await service.set(problem: nil)
        try await store.read(["mood"], in: "US")
        #expect(store.problem == nil)
    }

    @Test func nothingIsAskedWithoutAConnection() async throws {
        let store = AppleAdsStore(secrets: secrets, service: service)
        try await store.read(["mood"], in: "US")
        #expect(await service.asked.isEmpty)
    }

    // MARK: - Words

    @Test(arguments: [
        AppleAdsError.refused(details: "HTTP 400 · invalid_client"), .notAllowed(details: nil), .noAccount, .tooMany(retryAfter: 3), .offline(details: nil),
        .keychain(details: "errSecInteractionNotAllowed"), .server(details: "HTTP 503"),
    ])
    func everyErrorSaysWhatToDoAndKeepsApplesWordsForDetails(error: AppleAdsError) {
        #expect(error.copy.summary.count <= 110, "\(error.copy.summary)")
        #expect(!error.copy.summary.contains("HTTP"))
        if case let .refused(details) = error { #expect(error.copy.details == details) }
    }
}
