//
//  StorePageWordsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The keywords Check Words changes go through the Store Page: one queue,
/// one undo, and nothing while Apple has the version.
@MainActor
@Suite("Store Page keywords")
struct StorePageWordsTests {
    @Test func aWordIsAddedAfterTheLastAndUndone() async throws {
        let fixtures = WordsFixtures()
        let page = await fixtures.page()
        page.addKeyword("prompts", in: .englishUS)
        let change = try #require(fixtures.queue.change(id: WordsFixtures.changeID))
        #expect(change.newValue == "diary,mood,memories,prompts")
        #expect(change.oldValue == "diary,mood,memories")
        #expect(change.wordsText == "Keywords: “prompts” added")
        #expect(page.toast?.canUndo == true)
        #expect(page.toast?.actionTitle == "Review & Push")
        page.undoLastSuggestionBatch()
        #expect(page.nextValue(.keywords, in: .englishUS) == "diary,mood,memories")
        #expect(fixtures.queue.changes.isEmpty)
    }

    @Test func aWordIsTakenOutAndTheRestStaysAsTyped() async {
        let fixtures = WordsFixtures(keywords: "diary, mood ,Mood,memories")
        let page = await fixtures.page()
        page.removeKeyword("mood", in: .englishUS)
        #expect(page.nextValue(.keywords, in: .englishUS) == "diary,memories")
    }

    @Test func aSwapIsOneChangeWithOneUndo() async throws {
        let fixtures = WordsFixtures()
        let page = await fixtures.page()
        page.swapKeyword("mood", for: ["prompts", "calm"], in: .englishUS)
        #expect(fixtures.queue.changes.count == 1)
        let change = try #require(fixtures.queue.change(id: WordsFixtures.changeID))
        #expect(change.newValue == "diary,memories,prompts,calm")
        #expect(change.wordsText == "Keywords: “prompts” and “calm” in place of “mood”")
        #expect(page.toast?.text == "Swapped “mood” for “prompts” and “calm”. Nothing is sent yet.")
        page.undoLastSuggestionBatch()
        #expect(page.nextValue(.keywords, in: .englishUS) == "diary,mood,memories")
        #expect(fixtures.queue.changes.isEmpty)
    }

    @Test func openingAndGoingBack() async {
        let page = await WordsFixtures().page()
        page.openWords(WordsPlace(locale: .englishUS))
        #expect(page.words?.locale == .englishUS)
        #expect(page.tab == .next)
        page.closeWords()
        #expect(page.words == nil)
        #expect(page.editorLocale == .englishUS)
        #expect(page.editorFocus == .keywords)
        page.openWords(WordsPlace(locale: .german))
        page.pageDidOpen()
        #expect(page.words == nil, "The section opens on the texts")
    }

    @Test func whileAppleHasTheVersionTheWordsAreOnlyRead() async throws {
        let state = SampleReleaseState(.review)
        let queue = ChangeQueue()
        let app = StoreApp(id: DebugFixtures.AppID.lumen, name: "Lumen Journal", bundleID: "dev.example.lumen", sku: nil, primaryLocale: "en-US")
        let page = StorePageViewModel(app: app, services: SampleStorePageServices(releaseState: state), queue: queue)
        await page.load()
        let words = WordsViewModel(page: page, place: WordsPlace(locale: .englishUS))
        #expect(!words.canEdit)
        #expect(try !#require(words.lockReason).isEmpty)
        let before = words.keywords
        words.add("prompts")
        words.remove("mood")
        page.addKeyword("prompts", in: .englishUS)
        #expect(words.keywords == before)
        #expect(queue.changes.isEmpty)
        await words.readWords()
        #expect(words.rows.compactMap(\.reading.facts).count == words.words.count)
    }

    @Test func onlyKeywordsAreSaidAsWords() async throws {
        let fixtures = WordsFixtures()
        let page = await fixtures.page()
        page.edit(.subtitle, in: .englishUS, to: "Private, and calm")
        let change = try #require(fixtures.queue.change(id: StorePageContentFixtures.changeID(.englishUS, .subtitle)))
        #expect(change.wordsText == nil)
        page.edit(.keywords, in: .englishUS, to: "")
        #expect(fixtures.queue.change(id: WordsFixtures.changeID)?.wordsText == nil, "An empty field isn't a list of words")
    }
}
