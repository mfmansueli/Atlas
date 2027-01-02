//
//  IdeasViewModelTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Ideas from Apple, read from a fake Apple Ads: the order, what's in the
/// way, and what goes to the keywords.
@MainActor
@Suite("IdeasViewModel")
struct IdeasViewModelTests {
    private let fixtures = IdeasFixtures()

    // MARK: - Reading

    @Test func theWordsThePhrasesAndTheCategory() async throws {
        let tab = try await fixtures.tab()
        #expect(tab.isAsking)
        await tab.read()
        #expect(!tab.isAsking)
        #expect(tab.wordRows.map(\.word) == ["journal", "affirmations", "notebook", "prompts", "daily", "entries", "stickers"])
        #expect(tab.wordRows.map(\.state) == [.inField, .needsRoom, .fits, .fits, .inName, .fits, .fits])
        #expect(tab.wordRows.last?.score == AppleAdsScore.none, "Apple has no score for it in the country")
        #expect(tab.phraseRows.map(\.phrase) == ["mood tracker", "daily journal"])
        #expect(tab.genre == .lifestyle)
        #expect(tab.categoryRows.map(\.word) == ["recipes", "journal"])
        #expect(tab.categoryRows.last?.factsSpeech == "journal, popularity 62, in your field")
        #expect(tab.pause == nil)
        #expect(tab.problems.isEmpty)
        #expect(await fixtures.service.askedLists == [.words, .category, .phrases])
        #expect(await fixtures.service.askedAppIDs == ["app1"])
    }

    /// Both tabs show the same number for a word: the country's.
    @Test func bothTabsHaveOneSourceOfScores() async throws {
        let tab = try await fixtures.tab()
        await tab.read()
        #expect(tab.wordRows.first { $0.word == "journal" }?.score == tab.words.score(of: "journal"))
        #expect(tab.words.tableText(now: Date(timeIntervalSince1970: 1_798_000_000)).contains("1 to 100, for November"))
        // Make Room… compares with the person's own words.
        #expect(tab.words.score(of: "reflection") == .value(18))
    }

    @Test func nothingIsAskedInTheOtherTab() async throws {
        let tab = try await fixtures.tab()
        tab.words.tab = .yours
        await tab.read()
        #expect(await fixtures.service.askedLists.isEmpty)
        let key = tab.readKey
        tab.words.tab = .ideas
        #expect(tab.readKey != key, "Opening it asks")
    }

    @Test func severalWordsTogetherAreAPhrase() async throws {
        let tab = try await fixtures.tab()
        await fixtures.service.set(ideas: ["notebook", "mood tracker", "habit tracker"])
        await tab.read()
        #expect(tab.wordRows.map(\.word) == ["notebook"])
        #expect(Set(tab.phraseRows.map(\.phrase)) == ["mood tracker", "habit tracker", "daily journal"])
        #expect(tab.phraseRows.count == 3, "Each once")
    }

    @Test func aCountryWithoutIdeasKeepsTheCategory() async throws {
        let tab = try await fixtures.tab(country: "BR")
        await fixtures.service.set(phrases: [])
        await tab.read()
        #expect(tab.hasNoIdeas)
        #expect(tab.wordRows.isEmpty)
        #expect(tab.phraseRows.isEmpty)
        #expect(!tab.categoryRows.isEmpty)
        #expect(!tab.needsRoom)
    }

    // MARK: - The category

    @Test func aCategoryWithoutAListSaysSo() async throws {
        fixtures.words.services.primaryCategory = "MUSIC"
        let tab = try await fixtures.tab()
        await tab.read()
        #expect(tab.genre == nil)
        #expect(tab.categoryWithoutList == "Music")
        #expect(!tab.isReading(.category))
        #expect(await !fixtures.service.askedLists.contains(.category))

        await fixtures.service.set(list: [AppleAdsIdea(text: "minecraft", popularity: 95)], for: .games)
        let key = tab.readKey
        tab.words.sheet = .category
        tab.show(.games)
        #expect(tab.words.sheet == nil)
        #expect(tab.readKey != key)
        await tab.read()
        #expect(tab.categoryRows.map(\.word) == ["minecraft"])
        #expect(fixtures.words.services.categoryCount == 1)
    }

    // MARK: - What's in the way

    @Test func afterAPauseItGoesOnAlone() async throws {
        let tab = try await fixtures.tab()
        await fixtures.service.set(listProblem: .tooMany(retryAfter: 1), for: .phrases)
        let reading = Task { await tab.read() }
        while tab.pause == nil {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(tab.pause?.text == "7 words are here. The rest come in about a minute, on their own.")
        #expect(!tab.isAsking)
        #expect(tab.wordRows.count == 7)
        #expect(tab.isReading(.phrases))
        await fixtures.service.set(listProblem: nil, for: .phrases)
        await reading.value
        #expect(tab.pause == nil)
        #expect(tab.phraseRows.count == 2)
        #expect(await fixtures.service.askedLists == [.words, .category, .phrases, .phrases], "Nothing it had is asked for again")
    }

    @Test(arguments: [
        (0, 60.0, "The ideas come in about a minute, on their own."), (1, 20, "1 word is here. The rest come in about a minute, on their own."),
        (4, 60, "4 words are here. The rest come in about a minute, on their own."),
        (4, 200, "4 words are here. The rest come in about 4 minutes, on their own."),
    ])
    func aPauseSaysHowMuchIsHere(words: Int, wait: TimeInterval, text: String) {
        #expect(IdeasPause(words: words, wait: wait).text == text)
    }

    @Test func aListThatFailsLeavesTheOthers() async throws {
        let tab = try await fixtures.tab()
        await fixtures.service.set(listProblem: .server(details: "HTTP 500"), for: .category)
        await tab.read()
        #expect(tab.problems == [.category: .server(details: "HTTP 500")])
        #expect(tab.wordRows.count == 7)
        #expect(tab.phraseRows.count == 2)
        await fixtures.service.set(listProblem: nil, for: .category)
        let key = tab.readKey
        tab.tryAgain()
        #expect(tab.readKey != key)
        await tab.read()
        #expect(tab.problems.isEmpty)
        #expect(!tab.categoryRows.isEmpty)
    }

    @Test func aRefusedKeyStopsAndIsSaidOnce() async throws {
        let tab = try await fixtures.tab()
        await fixtures.service.set(listProblem: .refused(details: "HTTP 401"), for: .words)
        await tab.read()
        #expect(await fixtures.service.askedLists == [.words])
        #expect(!tab.isAsking)
        #expect(tab.problems[.words]?.ideasCopy.summary == "Apple Ads no longer accepts this key. Connect again to see the ideas.")
        #expect(tab.problems[.words] == tab.problems[.category])
    }

    @Test func scoresThatDontComeLeaveTheWords() async throws {
        let tab = try await fixtures.tab()
        await fixtures.service.set(problem: .server(details: nil))
        await tab.read()
        #expect(!tab.isAsking)
        #expect(tab.wordRows.map(\.word) == IdeasFixtures.ideas, "Apple's own order")
        #expect(tab.wordRows.allSatisfy { $0.score == .unread })
        #expect(tab.scoreProblem == .server(details: nil))
    }

    // MARK: - Deciding

    @Test func anIdeaGoesToTheKeywords() async throws {
        let tab = try await fixtures.tab()
        await tab.read()
        let notebook = try #require(tab.wordRows.first { $0.word == "notebook" })
        tab.add(notebook)
        #expect(tab.words.keywords == IdeasFixtures.keywords + ",notebook")
        #expect(tab.words.countText == "97 of 100")
        #expect(tab.words.isNearLimit)
        #expect(tab.words.page.toast?.text == "Added “notebook”. Nothing is sent yet.")
        #expect(tab.wordRows.first { $0.word == "notebook" }?.state == .added)
        #expect(tab.words.isAdded("notebook"))
        #expect(!tab.words.isAdded("mood"))
        #expect(tab.words.tab == .ideas)
        tab.words.page.undoLastSuggestionBatch()
        #expect(tab.words.keywords == IdeasFixtures.keywords)
        #expect(tab.wordRows.first { $0.word == "notebook" }?.state == .fits)
    }

    @Test func aPhraseBringsItsMissingWord() async throws {
        let tab = try await fixtures.tab()
        await tab.read()
        let tracker = try #require(tab.phraseRows.first)
        tab.add(tracker)
        #expect(tab.words.keywords.hasSuffix(",tracker"))
        #expect(tab.phraseRows.first?.state == .nothingToAdd)
        #expect(tab.words.page.toast?.text == "Added “tracker”. Nothing is sent yet.")
    }

    @Test func nearTheLimitEveryIdeaNeedsRoom() async throws {
        let fixtures = IdeasFixtures(keywords: IdeasFixtures.keywords + ",prompts")
        let tab = try await fixtures.tab()
        await tab.read()
        #expect(tab.needsRoom)
        #expect(tab.roomTitle == "4 characters left")
        #expect(tab.words.fieldSpeech == "Keywords, 96 of 100 characters")
        #expect(tab.roomText(for: ["entries"]) == "It needs 8 characters with the comma, and 4 are left. Choose a word to take out.")
        #expect(tab.roomText(for: ["five", "minute"]) == "They need 12 characters with the commas, and 4 are left. Choose a word to take out.")
    }

    /// The design's: “entries” in place of “reflection”, one change.
    @Test func makingRoomIsOneChange() async throws {
        let fixtures = IdeasFixtures(keywords: IdeasFixtures.keywords + ",prompts")
        let tab = try await fixtures.tab()
        await tab.read()
        tab.makeRoom(for: ["entries"])
        #expect(tab.words.sheet == .makeRoom(["entries"]))
        let choice = try #require(tab.choices(for: ["entries"]).first)
        #expect(choice.word == "reflection")
        tab.swap(choice, for: ["entries"])
        #expect(tab.words.sheet == nil)
        #expect(tab.words.countText == "93 of 100")
        #expect(tab.words.fieldSpeech == "Keywords, 93 of 100 characters, not pushed")
        #expect(tab.words.page.toast?.text == "Swapped “reflection” for “entries”. Nothing is sent yet.")
        let changes = fixtures.words.queue.changes
        #expect(changes.count == 1)
        #expect(changes.first?.wordsText == "Keywords: “entries” in place of “reflection”")
        tab.words.page.undoLastSuggestionBatch()
        #expect(tab.words.keywords == IdeasFixtures.keywords + ",prompts")
        #expect(fixtures.words.queue.changes.isEmpty)
    }

    /// A chip's apps are in the other tab.
    @Test func aChipOpensYourWords() async throws {
        let tab = try await fixtures.tab()
        tab.words.showApps(of: "mood")
        #expect(tab.words.tab == .yours)
        #expect(tab.words.shownWord == "mood")
    }
}
