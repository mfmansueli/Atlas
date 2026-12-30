//
//  WordsPopularityTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Check Words with Apple Ads: the order of the table, the scores on a
/// suggestion's card, and what happens when Apple refuses.
@MainActor
@Suite("Check Words popularity")
struct WordsPopularityTests {
    private let service = FakeAppleAdsService(scores: ["diary": 40, "mood": 47, "prompts": 36, "memories": 29])

    @Test func wordsAreInTheScoresOrder() async throws {
        let fixtures = WordsFixtures(keywords: "self care,diary,mood")
        let words = try await fixtures.words(ads: AppleAdsFixtures.connectedStore(service))
        #expect(words.hasPopularity)
        await words.readPopularity()
        #expect(words.rows.map(\.word) == ["mood", "diary", "self care"])
        #expect(words.score(of: "self care") == .none)
        #expect(await service.asked.count == 1, "All the words in one question")
        #expect(await service.asked.first?.country == "US")
        #expect(words.tableText(now: Date(timeIntervalSince1970: 1_798_000_000)).contains("1 to 100, for November"))
        #expect(words.tableText().contains("It isn’t a number of searches"))
    }

    @Test func withoutAppleAdsThereAreNoScores() async {
        let words = await WordsFixtures().words(ads: AppleAdsStore(secrets: InMemorySecretStore(), service: service))
        await words.readPopularity()
        #expect(!words.hasPopularity)
        #expect(words.tableText() == "What Apple’s public search shows for each word.")
        #expect(await service.asked.isEmpty)
    }

    /// The assistant never gets a score: Atlas adds both to its reason.
    @Test func theCardGetsBothScoresFromAtlas() async throws {
        let fixtures = WordsFixtures()
        let page = await fixtures.page()
        fixtures.suggest("diary,mood,prompts")
        page.queueDidChange()
        let words = try WordsViewModel(page: page, place: WordsPlace(locale: .englishUS), ads: AppleAdsFixtures.connectedStore(service))
        let suggestion = try #require(words.suggestion)
        #expect(words.shown(suggestion).reason == "Lumen has daily prompts.", "No score yet")
        await words.readPopularity()
        #expect(words.shown(suggestion).reason == "Lumen has daily prompts. Popularity 36, against 29 for “memories”.")
        #expect(fixtures.suggestions.toReview(for: page.app.id, area: .storePage).allSatisfy { !$0.reason.contains("Popularity") })

        await service.set(scores: ["memories": 29], month: AppleAdsMonth(year: 2026, month: 11))
        let without = try WordsViewModel(page: page, place: WordsPlace(locale: .englishUS), ads: AppleAdsFixtures.connectedStore(service))
        await without.readPopularity()
        #expect(without.scoresText == "It has no popularity score. “memories” has 29.")
    }

    @Test func aReasonWithoutAFullStopGetsOne() async throws {
        let fixtures = WordsFixtures()
        let page = await fixtures.page()
        fixtures.suggest("diary,mood,prompts", reason: "Lumen has daily prompts")
        page.queueDidChange()
        let words = try WordsViewModel(page: page, place: WordsPlace(locale: .englishUS), ads: AppleAdsFixtures.connectedStore(service))
        await words.readPopularity()
        let suggestion = try #require(words.suggestion)
        #expect(words.shown(suggestion).reason == "Lumen has daily prompts. Popularity 36, against 29 for “memories”.")
    }

    @Test func aRefusedKeyIsSaidAndTheWordsStay() async throws {
        await service.set(problem: .refused(details: "HTTP 401"))
        let words = try await WordsFixtures().words(ads: AppleAdsFixtures.connectedStore(service))
        await words.readPopularity()
        #expect(words.popularityError == .refused(details: "HTTP 401"))
        #expect(words.popularityError?.connectedCopy.summary.contains("Connect again") == true, "There are no IDs on screen to check")
        #expect(words.score(of: "mood") == .unread)
        await words.readWords()
        #expect(words.rows.compactMap(\.reading.facts).count == 3)
        words.tryAgain()
        #expect(words.popularityError == nil)
    }

    @Test func afterTooManyItAsksAgainAlone() async throws {
        await service.set(problem: .tooMany(retryAfter: 1))
        let words = try await WordsFixtures().words(ads: AppleAdsFixtures.connectedStore(service))
        let reading = Task { await words.readPopularity() }
        while words.popularityError == nil {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(words.popularityError == .tooMany(retryAfter: 1))
        await service.set(problem: nil)
        await reading.value
        #expect(words.popularityError == nil)
        #expect(words.score(of: "mood") == .value(47))
    }
}
