//
//  AppleAdsStore.swift
//  Atlas
//

import Foundation
import Observation

/// The connection to Apple Ads, for the whole Mac: Check Words reads
/// popularity through it, and Settings → Accounts shows and ends it. What
/// Apple answered stays in memory: it's the account's own data, and
/// Apple's terms keep it to the people who work with it, so nothing of it
/// goes to a file, an assistant or anyone else.
@MainActor
@Observable
final class AppleAdsStore {
    /// How many of the user's accounts are tried for one that may read.
    static let accountsTried = 5
    /// A word anyone's App Store has a score for: connecting ends with one
    /// real question, so “Connected” means the score can be read.
    static let trialWord = "weather"
    static let trialCountry = "US"

    private(set) var connection: AppleAdsConnection?
    /// Why the saved connection stopped working.
    private(set) var problem: AppleAdsError?
    private var popularity: [String: AppleAdsPopularity] = [:]
    /// The words asked for in each country, scored or not.
    private var asked: [String: Set<String>] = [:]
    private var reading: [String: Set<String>] = [:]
    /// Ideas from Apple (`AppleAdsStore+Ideas`).
    private(set) var ideaAnswers = AppleAdsIdeaAnswers()

    @ObservationIgnored private let vault: AppleAdsVault
    @ObservationIgnored private let service: any AppleAdsService
    @ObservationIgnored private var isLoaded = false

    init(secrets: any SecretStore, service: any AppleAdsService) {
        vault = AppleAdsVault(secrets: secrets)
        self.service = service
    }

    var isConnected: Bool { connection != nil }

    /// Reads the Keychain, the first time something needs the connection.
    func load() {
        guard !isLoaded else { return }
        isLoaded = true
        connection = vault.connection()
    }

    // MARK: - Connecting

    /// The public half of the key the sheet offers.
    func publicKey() throws(AppleAdsError) -> String {
        try pendingKey().publicPEM
    }

    private func pendingKey() throws(AppleAdsError) -> AppleAdsKey {
        do { return try vault.pendingKey() } catch { throw .keychain(details: AppleErrorCopy.details(for: error)) }
    }

    /// Checks the IDs with the sheet's key and saves them once a score
    /// could be read. The connection in use stays until then.
    func connect(_ ids: AppleAdsIDs) async throws(AppleAdsError) {
        let credentials = try AppleAdsCredentials(ids: ids.trimmed, key: pendingKey())
        let accounts = try await service.accounts(for: credentials)
        guard !accounts.isEmpty else { throw .noAccount }
        var refusal = AppleAdsError.noAccount
        for account in accounts.prefix(Self.accountsTried) {
            let candidate = AppleAdsConnection(credentials: credentials, account: account)
            do throws(AppleAdsError) {
                _ = try await service.popularity(of: [Self.trialWord], in: Self.trialCountry, for: candidate)
            } catch {
                // Another of the accounts may allow it.
                guard case .notAllowed = error else { throw error }
                refusal = error
                continue
            }
            do { try vault.save(candidate) } catch { throw .keychain(details: AppleErrorCopy.details(for: error)) }
            use(candidate)
            return
        }
        throw refusal
    }

    /// Forgets the key, the IDs and the scores. Apple Ads keeps the public
    /// half until the person deletes it there. A key the Keychain didn't
    /// delete isn't gone, so then it stays connected and says why.
    func disconnect() {
        do {
            try vault.removeAll()
            use(nil)
        } catch {
            problem = .keychain(details: AppleErrorCopy.details(for: error))
        }
    }

    private func use(_ connection: AppleAdsConnection?) {
        isLoaded = true
        self.connection = connection
        problem = nil
        popularity = [:]
        asked = [:]
        reading = [:]
        ideaAnswers = AppleAdsIdeaAnswers()
    }

    // MARK: - Ideas

    /// Asks for one list and keeps it, unless the connection changed
    /// meanwhile. Only a refused key is the connection's problem: an
    /// account that can't read ideas can still read scores.
    func ask<Answer: Sendable>(
        _ question: @Sendable (any AppleAdsService, AppleAdsConnection) async throws(AppleAdsError) -> Answer,
        keep: (inout AppleAdsIdeaAnswers, Answer) -> Void
    ) async throws(AppleAdsError) {
        load()
        guard let connection else { return }
        do throws(AppleAdsError) {
            let answer = try await question(service, connection)
            guard self.connection == connection else { return }
            keep(&ideaAnswers, answer)
        } catch {
            if case .refused = error, self.connection == connection { problem = error }
            throw error
        }
    }

    // MARK: - Popularity

    func score(of word: String, in country: String) -> AppleAdsScore {
        let word = StoreSearchQuery.key(word), country = country.uppercased()
        if let score = popularity[country]?.scores[word] { return .value(score) }
        if asked[country]?.contains(word) == true { return .none }
        return reading[country]?.contains(word) == true ? .reading : .unread
    }

    /// The month the country's scores are for, once one came.
    func month(in country: String) -> AppleAdsMonth? {
        popularity[country.uppercased()]?.month
    }

    /// Asks for the words that weren't asked for yet, together.
    func read(_ words: [String], in country: String) async throws(AppleAdsError) {
        load()
        guard let connection else { return }
        let country = country.uppercased()
        let missing = Set(words.map(StoreSearchQuery.key)).subtracting(asked[country] ?? []).subtracting([""])
        guard !missing.isEmpty else { return }
        reading[country, default: []].formUnion(missing)
        defer { reading[country]?.subtract(missing) }
        do throws(AppleAdsError) {
            let answer = try await service.popularity(of: missing.sorted(), in: country, for: connection)
            guard self.connection == connection else { return }
            keep(answer, asked: missing, in: country)
            problem = nil
        } catch {
            if error.needsNewConnection, self.connection == connection { problem = error }
            throw error
        }
    }

    /// A newer month than the one kept makes the older scores another
    /// month's: they're asked for again.
    private func keep(_ answer: AppleAdsPopularity, asked words: Set<String>, in country: String) {
        guard let kept = popularity[country], let month = kept.month, let newMonth = answer.month, month != newMonth else {
            let scores = (popularity[country]?.scores ?? [:]).merging(answer.scores) { _, new in new }
            popularity[country] = AppleAdsPopularity(country: country, month: answer.month ?? popularity[country]?.month, scores: scores)
            asked[country, default: []].formUnion(words)
            return
        }
        popularity[country] = answer
        asked[country] = words
    }
}
