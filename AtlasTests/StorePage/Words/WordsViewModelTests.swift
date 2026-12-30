//
//  WordsViewModelTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Check Words' model: which word shows, what's read, the suggestion, and
/// what's said after a push.
@MainActor
@Suite("WordsViewModel")
struct WordsViewModelTests {
    // MARK: - Reading

    @Test func everyWordIsReadOnce() async {
        let fixtures = WordsFixtures()
        let words = await fixtures.words()
        #expect(words.reading(of: "mood") == .reading)
        await words.readWords()
        #expect(words.words == ["diary", "mood", "memories"])
        #expect(words.rows.map(\.word) == words.words, "Without Apple Ads they stay in the field's order")
        #expect(words.rows.compactMap(\.reading.facts).map(\.withManyRatings) == [1, 1, 1])
        #expect(words.pause == nil)
        await words.readWords()
        #expect(fixtures.asked.all.count == 3)
        #expect(fixtures.asked.all.first?.query()?.contains("country=us") == true)
    }

    @Test func aPauseSaysSoAndGoesOnAlone() async {
        let fixtures = WordsFixtures()
        let start = StoreSearchFixtures.date, refusals = AskedURLs(), watcher = WordsPauseWatcher()
        var lookup = StoreSearchFixtures.lookup(asked: fixtures.asked) { url in
            if StoreSearchFixtures.term(of: url) == "memories", refusals.all.isEmpty {
                refusals.add(url)
                throw StoreRatingRefusal(statusCode: 403)
            }
            return StoreSearchFixtures.anyBody(for: url)
        }
        let waits = AskedURLs()
        lookup.now = { waits.all.isEmpty ? start : start.addingTimeInterval(70) }
        lookup.wait = {
            await watcher.look()
            waits.add(URL(filePath: "/waited"))
            return true
        }
        fixtures.services.storeSearch = lookup
        let words = await fixtures.words()
        watcher.model = words
        await words.readWords()
        #expect(watcher.pauses == [WordsPause(isRefused: true, done: 2, total: 3)], "What the page says while it waits")
        #expect(words.reading(of: "memories").facts != nil)
        #expect(words.pause == nil)
        #expect(fixtures.asked.words.count { $0 == "memories" } == 2)
    }

    @Test func wordsThatFailAreCountedAndTriedAgain() async {
        let fixtures = WordsFixtures()
        fixtures.services.storeSearch = StoreSearchFixtures.lookup { _ in throw URLError(.notConnectedToInternet) }
        let words = await fixtures.words()
        await words.readWords()
        #expect(words.failedCount == 3)
        let key = words.readKey
        words.tryAgain()
        #expect(words.readKey != key, "The page asks again")
        fixtures.services.storeSearch = StoreSearchFixtures.lookup()
        await words.readWords()
        #expect(words.failedCount == 0)
    }

    @Test func anotherCountryIsAnotherQuestion() async {
        let fixtures = WordsFixtures()
        let words = await fixtures.words()
        await words.readWords()
        words.sheet = .country
        words.show(country: "gb")
        #expect(words.sheet == nil)
        #expect(words.country == "GB")
        #expect(words.reading(of: "mood") == .reading)
        await words.readWords()
        #expect(fixtures.asked.all.count == 6)
        words.show(country: "US")
        #expect(words.reading(of: "mood").facts != nil, "Coming back asks nothing")
    }

    // MARK: - The chosen word

    @Test func theFirstWordShowsUntilOneIsPicked() async {
        let words = await WordsFixtures().words()
        #expect(words.shownWord == "diary")
        #expect(words.selectedRow == "diary")
        words.pickRow(by: 1)
        #expect(words.shownWord == "mood")
        words.pickRow(by: 5)
        #expect(words.shownWord == "memories")
        words.pickRow(by: -9)
        #expect(words.shownWord == "diary")
        let placed = await WordsFixtures().words(WordsPlace(locale: .englishUS, word: "Mood"))
        #expect(placed.shownWord == "mood")
    }

    @Test func aSuggestionShowsTheWordItBringsBesideTheOneItTakes() async throws {
        let fixtures = WordsFixtures()
        let page = await fixtures.page()
        fixtures.suggest("diary,mood,prompts")
        page.queueDidChange()
        let words = WordsViewModel(page: page, place: WordsPlace(locale: .englishUS))
        #expect(words.swap == WordSwap(removed: ["memories"], added: ["prompts"]))
        #expect(words.selectedRow == "memories")
        #expect(words.shownWord == "prompts")
        #expect(words.words.contains("memories"), "Nothing changed yet")

        try words.accept(#require(words.suggestion))
        #expect(words.words == ["diary", "mood", "prompts"])
        #expect(words.shownWord == "prompts")
        #expect(page.toast?.text == "Swapped “memories” for “prompts”. Nothing is sent yet.")
        #expect(fixtures.queue.change(id: WordsFixtures.changeID)?.source == .assistant(client: "Claude Code"))
    }

    @Test func dismissingLeavesTheWords() async throws {
        let fixtures = WordsFixtures()
        let page = await fixtures.page()
        fixtures.suggest("diary,mood,prompts")
        page.queueDidChange()
        let words = WordsViewModel(page: page, place: WordsPlace(locale: .englishUS))
        try words.dismiss(#require(words.suggestion))
        #expect(words.suggestion == nil)
        #expect(words.words == ["diary", "mood", "memories"])
        #expect(fixtures.queue.changes.isEmpty)
    }

    // MARK: - After a push

    @Test func aPushSaysPeopleCanFindItOnceTheVersionIsOut() async {
        let fixtures = WordsFixtures()
        let words = await fixtures.words()
        words.add("prompts")
        words.followPush()
        words.page.toast = nil
        // Sent: the change leaves, and the next read has the new text.
        fixtures.queue.remove(pushed: WordsFixtures.changeID)
        words.page.queueDidChange()
        words.followPush()
        #expect(words.page.toast == nil, "Not before App Store Connect has it")
        fixtures.services.contents["v2"]?.texts[.englishUS]?[.keywords] = "diary,mood,memories,prompts"
        await words.page.load()
        words.followPush()
        #expect(words.page.toast?.text == "Sent. People can find Lumen Journal by “prompts” once 2.0 is out.")
    }

    @Test func aDiscardSaysNothing() async {
        let fixtures = WordsFixtures()
        let words = await fixtures.words()
        words.add("prompts")
        words.followPush()
        words.page.toast = nil
        fixtures.queue.discard(id: WordsFixtures.changeID)
        words.page.queueDidChange()
        words.followPush()
        #expect(words.page.toast == nil)
        #expect(words.words == ["diary", "mood", "memories"])
    }

    @Test func manyWordsArentNamed() async {
        let words = await WordsFixtures().words()
        #expect(words.sentText(["a", "b", "c", "d"]) == "Sent. The new keywords count once 2.0 is out.")
    }

    // MARK: - Words said

    @Test func theSourceSaysItsDay() {
        #expect(WordsViewModel.sourceText(.now) == "From Apple’s public search, today.")
        #expect(WordsViewModel.sourceText(.now.addingTimeInterval(-24 * 3600)) == "From Apple’s public search, yesterday.")
    }
}
