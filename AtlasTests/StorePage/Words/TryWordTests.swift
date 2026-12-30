//
//  TryWordTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Try a Word: it asks for the word that's typed, and adds it.
@MainActor
@Suite("Try a Word")
struct TryWordTests {
    @Test func theWordIsAskedForOnceTypingStops() async {
        let fixtures = WordsFixtures()
        let words = await fixtures.words()
        words.trying = " Prompts "
        await words.tryWord(after: .zero)
        #expect(fixtures.asked.words == ["prompts"])
        #expect(words.reading(of: "prompts").facts?.total == 2)
        #expect(words.tryingText(words.reading(of: "prompts")) == "Some apps Apple shows for it: prompts Diary and Quiet Pages.")

        let typing = Task { await words.tryWord(after: .seconds(60)) }
        words.trying = "pro"
        let half = Task { await words.tryWord(after: .seconds(60)) }
        typing.cancel()
        half.cancel()
        await half.value
        #expect(fixtures.asked.words == ["prompts"], "Half a word costs nothing")
    }

    /// A score is always shown with its country and month.
    @Test func theScoreSaysItsMonth() async throws {
        let service = FakeAppleAdsService(scores: ["prompts": 36])
        let words = try await WordsFixtures().words(ads: AppleAdsFixtures.connectedStore(service))
        #expect(words.tryingMonthText == nil)
        words.trying = "prompts"
        await words.tryWord(after: .zero)
        #expect(words.score(of: "prompts") == .value(36))
        #expect(words.tryingMonthText?.contains("November") == true)
    }

    @Test func nothingIsAskedForNoWordOrSeveral() async {
        let fixtures = WordsFixtures()
        let words = await fixtures.words()
        for text in ["", "  ", "one,two"] {
            words.trying = text
            await words.tryWord(after: .zero)
        }
        #expect(fixtures.asked.all.isEmpty)
    }

    @Test func aSearchThatFailsDoesntStopTheWord() async {
        let fixtures = WordsFixtures()
        fixtures.services.storeSearch = StoreSearchFixtures.lookup { _ in throw URLError(.timedOut) }
        let words = await fixtures.words(WordsPlace(locale: .englishUS, sheet: .tryWord, trying: "prompts"))
        #expect(words.sheet == .tryWord)
        await words.tryWord(after: .zero)
        #expect(words.tryingText(words.reading(of: "prompts")) == "Apple’s search didn’t answer. You can still add the word.")
        words.add(words.trying)
        #expect(words.sheet == nil)
        #expect(words.trying.isEmpty)
        #expect(words.keywords == "diary,mood,memories,prompts")
        #expect(words.shownWord == "prompts")
        #expect(words.page.toast?.text == "Added “prompts”. Nothing is sent yet.")
    }

    @Test func aWordThatDoesntFitIsntAdded() async {
        let fixtures = WordsFixtures()
        let words = await fixtures.words()
        for word in ["mood", "one,two", String(repeating: "a", count: 99)] {
            words.add(word)
        }
        #expect(words.keywords == "diary,mood,memories")
        #expect(fixtures.queue.changes.isEmpty)
    }
}
