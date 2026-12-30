//
//  StorePageReadingTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The page around the texts: what's read and what's written, whose texts a
/// language without a page shows, what the picker says, and what the
/// preview shows.
@MainActor
@Suite("Store Page reading")
struct StorePageReadingTests {
    private typealias Fixtures = StorePageContentFixtures

    private let queue = ChangeQueue()
    private let suggestions = FieldSuggestionStore()

    private func makeModel(_ contents: [StorePageContent] = [Fixtures.liveOnly]) async -> StorePageViewModel {
        let model = StorePageViewModel(app: Fixtures.app, services: FakeStorePageServices(contents: contents), queue: queue, suggestions: suggestions)
        await model.load()
        return model
    }

    private func contents(_ state: ListingVersionState) -> [StorePageContent] {
        let pages = StoreVersionFixtures.pages(state)
        return [pages.next, pages.live].compactMap(\.self)
    }

    // MARK: - Texts to read

    @Test func theAppStoreTabIsToReadAndTheNextOneToWrite() async {
        let model = await makeModel()
        #expect(model.tab == .live)
        #expect(model.isReading)
        model.tab = .next
        #expect(!model.isReading)
    }

    @Test func aVersionWithAppleIsToRead() async throws {
        let model = await makeModel(contents(.inReview))
        #expect(model.tab == .next)
        #expect(model.isReading)
        let texts = model.readTexts(in: .englishUS)
        #expect(texts.map(\.field) == model.listing?.fields)
        #expect(try #require(texts.first { $0.field == .name }).text == model.value(.name, in: .englishUS))
        #expect(model.languageStatus(.englishUS) == "Sent to Apple")
    }

    /// The live tab shows what people see, not what waits in Review & Push.
    @Test func whatPeopleSeeStaysWhilePromotionalTextWaits() async throws {
        let model = await makeModel()
        model.edit(.promotionalText, in: .englishUS, to: "New today.")
        let text = try #require(model.readTexts(in: .englishUS).first { $0.field == .promotionalText })
        #expect(text.text == "Weekly Reflections are here.")
        #expect(model.value(.promotionalText, in: .englishUS) == "New today.")
    }

    @Test func aLanguageWithoutAPageShowsTheOnePeopleSee() async {
        let model = await makeModel()
        model.addLocale(.french)
        model.tab = .live
        #expect(model.editorLocale == .french)
        #expect(model.shownLanguage(for: .french) == .englishUS)
        #expect(model.readTexts(in: .french).allSatisfy { $0.language == .englishUS })
        #expect(model.readTexts(in: .french).first { $0.field == .name }?.text.isEmpty == false)
        #expect(model.languageStatus(.french) == "Not on the App Store yet")
        #expect(model.languageStatus(.englishUS) == "On the App Store")
        model.tab = .next
        #expect(model.shownLanguage(for: .french) == .french)
    }

    @Test func whatsNewNamesItsVersionAndLinksReadFromTheLeft() {
        let whatsNew = StorePageReadText(field: .whatsNew, text: "Fixes", versionString: "1.3", language: .hebrew)
        #expect(whatsNew.note == "in 1.3")
        #expect(whatsNew.isRightToLeft)
        let link = StorePageReadText(field: .supportURL, text: "https://lumen.app", language: .hebrew)
        #expect(!link.isRightToLeft)
        #expect(link.note == nil)
        #expect(StorePageReadText(field: .keywords, text: "", language: .englishUS).note == "Only App Store search reads them")
    }

    // MARK: - The picker

    @Test func suggestionsAreCountedOnlyWhereTheyCanBeAccepted() async throws {
        suggest("Reflect every week")
        let model = await makeModel()
        let live = try #require(model.languageBarModel(acceptsRightAway: true))
        #expect(!live.countsSuggestions)
        #expect(live.totalCount == 0)
        #expect(live.pickerLine == "On the App Store")
        #expect(!live.marksSuggestionsHere)
        #expect(live.pickerAccessibilityText == "Language: English (U.S.). On the App Store. Choose another language.")

        model.tab = .next
        let next = try #require(model.languageBarModel(acceptsRightAway: true))
        #expect(next.countsSuggestions)
        #expect(next.totalCount >= 1)
        #expect(next.statusText == nil)
        #expect(next.marksSuggestionsHere)
    }

    // MARK: - The preview

    @Test func thePreviewFollowsTheTab() async {
        let model = await makeModel()
        #expect(model.previewTitle == "On the App Store")
        #expect(model.previewSubtitle(in: .englishUS) == "What people see now")
        #expect(!model.showsSuggestedPreview(in: .englishUS))

        model.edit(.promotionalText, in: .englishUS, to: "New today.")
        #expect(model.previewSubtitle(in: .englishUS) == "After you push")
        let preview = model.previewModel(in: .englishUS, showsSuggested: true)
        #expect(preview.promotionalText == AppStorePreviewText(value: "New today.", isChanged: true))
        #expect(!preview.name.isChanged)

        model.tab = .next
        #expect(model.previewTitle == "Preview")
        #expect(model.previewSubtitle(in: .englishUS) == "How 1.10 will look")
    }

    @Test func suggestedShowsOnlyWithSuggestions() async {
        suggest("Reflect every week")
        let model = await makeModel()
        model.tab = .next
        #expect(model.showsSuggestedPreview(in: .englishUS))
        #expect(model.previewModel(in: .englishUS, showsSuggested: true).subtitle.isSuggested)
        #expect(!model.previewModel(in: .englishUS, showsSuggested: true).subtitle.isChanged)
    }

    /// The App Store has no What's New for an app's first version.
    @Test func aFirstVersionSaysWhyItHasNoWhatsNew() async {
        var content = Fixtures.editable
        content.version = StorePageVersion(id: "v2", listingVersion: StorePageFixtures.firstVersion, platform: "IOS")
        content.versions = [content.version]
        let first = await makeModel([content]).previewModel(in: .englishUS, showsSuggested: false)
        #expect(first.whatsNewNote == "Not shown for a first version")
        #expect(first.whatsNew == AppStorePreviewText())
        #expect(await makeModel().previewModel(in: .englishUS, showsSuggested: false).whatsNewNote == nil)
    }

    // MARK: - Change Number

    @Test func changeNumberStartsFromTheNumberItHas() async {
        let model = await makeModel()
        model.startNextVersion()
        #expect(model.nextNumberStart.versionString == "1.10")
        #expect(model.changeNextNumber(to: "2.0") == nil)
        #expect(model.nextNumberStart.versionString == "2.0")
        // One the App Store has already says why it can't.
        #expect(model.changeNextNumber(to: "1.9") != nil)
        #expect(model.nextNumberStart.versionString == "2.0")
    }

    // MARK: - Undo

    /// Undoing what started the version leaves nothing started, on the tab
    /// it was accepted from.
    @Test func undoingWhatStartedTheVersionLeavesItUnstarted() async throws {
        suggest("Reflect every week")
        let model = await makeModel()
        try model.acceptSuggestion(#require(model.shownSuggestion(.subtitle, in: .englishUS)))
        #expect(model.context?.stage == .writing)
        #expect(model.tab == .next)
        model.undoLastSuggestionBatch()
        #expect(queue.changes.isEmpty)
        #expect(queue.drafts.isEmpty)
        #expect(model.context?.stage == .notStarted)
        #expect(model.tab == .live)
        #expect(model.suggestionCount(in: .englishUS) >= 1)
    }

    @Test func undoKeepsAVersionWithSomethingElseInIt() async throws {
        suggest("Reflect every week")
        let model = await makeModel()
        try model.acceptSuggestion(#require(model.shownSuggestion(.subtitle, in: .englishUS)))
        model.edit(.keywords, in: .englishUS, to: "diary,mood")
        model.undoLastSuggestionBatch()
        #expect(model.context?.stage == .writing)
        #expect(model.nextValue(.keywords, in: .englishUS) == "diary,mood")
        #expect(model.tab == .next)
    }

    @Test func undoKeepsAVersionThatWasStartedBefore() async throws {
        suggest("Reflect every week")
        let model = await makeModel()
        model.startNextVersion()
        try model.acceptSuggestion(#require(model.shownSuggestion(.subtitle, in: .englishUS)))
        model.undoLastSuggestionBatch()
        #expect(queue.changes.isEmpty)
        #expect(model.context?.stage == .writing)
        #expect(model.tab == .next)
    }

    // MARK: - Helpers

    @discardableResult
    private func suggest(_ value: String) -> FieldSuggestion {
        suggestions.add(
            appID: Fixtures.app.id, target: .storePage(.englishUS, .subtitle), value: value, reason: "9 of 10 reviews say so.",
            source: .assistant(client: "Claude Code")
        ).suggestion
    }
}
