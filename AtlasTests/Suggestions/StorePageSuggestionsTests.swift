//
//  StorePageSuggestionsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Suggestions on the Store Page editor, on the fixture listing (English
/// with every field, German without its URLs): the built-in checks,
/// accepting one, all or everywhere, undoing, and the bar's counts.
@MainActor
@Suite("Store Page suggestions")
struct StorePageSuggestionsTests {
    private let app = StorePageContentFixtures.app
    private let queue = ChangeQueue()
    private let store = FieldSuggestionStore()
    private let claude = SuggestionSource.assistant(client: "Claude Code")

    private func loaded() async -> StorePageViewModel {
        let model = StorePageViewModel(app: app, services: FakeStorePageServices(), queue: queue, suggestions: store)
        await model.load()
        return model
    }

    @discardableResult
    private func suggest(_ field: ListingField, in locale: StoreLocale, _ value: String, source: SuggestionSource? = nil) -> FieldSuggestion {
        store.add(appID: app.id, target: .storePage(locale, field), value: value, reason: "From the commits.", source: source ?? claude).suggestion
    }

    /// Alba's URLs: open, but the fields already hold them, so the editor
    /// doesn't show them and the badge mustn't promise them.
    @Test func theBadgeCountsOnlyWhatTheEditorShows() async {
        let model = await loaded()
        let held = suggest(.description, in: .englishUS, model.value(.description, in: .englishUS))
        let shown = suggest(.whatsNew, in: .englishUS, "• Weekly reflections")

        model.queueDidChange()

        let toReview = store.toReview(for: app.id, area: .storePage)
        #expect(toReview.count == model.totalSuggestionCount)
        #expect(toReview.contains { $0.id == shown.id })
        #expect(!toReview.contains { $0.id == held.id })
    }

    @Test func acceptingTakesOneOffTheBadge() async {
        let model = await loaded()
        let suggestion = suggest(.whatsNew, in: .englishUS, "• Weekly reflections")
        model.queueDidChange()
        let before = store.toReview(for: app.id, area: .storePage).count

        model.acceptSuggestion(suggestion)
        #expect(store.toReview(for: app.id, area: .storePage).count == before - 1)
    }

    @Test func emptyURLsGetTheOnesOtherLanguagesUse() async throws {
        let model = await loaded()
        let support = try #require(model.shownSuggestion(.supportURL, in: .german))
        #expect(support.source == .builtIn)
        #expect(support.value == "https://lumen.example/support")
        #expect(model.suggestionCount(in: .german) > 0)
    }

    @Test func acceptingQueuesTheValueTaggedWithTheAssistant() async throws {
        let model = await loaded()
        model.acceptSuggestion(suggest(.whatsNew, in: .englishUS, "• Weekly reflections"))
        let change = try #require(queue.change(id: StorePageContentFixtures.changeID(.englishUS, .whatsNew)))
        #expect(change.newValue == "• Weekly reflections")
        #expect(change.source == .assistant(client: "Claude Code"))
        #expect(model.value(.whatsNew, in: .englishUS) == "• Weekly reflections")
        #expect(model.provenance(.whatsNew, in: .englishUS)?.source == claude)
        #expect(model.toast?.canUndo == true)
        #expect(model.shownSuggestion(.whatsNew, in: .englishUS) == nil)
    }

    @Test func anAcceptedValueReplacesYourEditInsteadOfConflicting() async throws {
        let model = await loaded()
        model.edit(.whatsNew, in: .englishUS, to: "Mine")
        model.acceptSuggestion(suggest(.whatsNew, in: .englishUS, "Theirs"))
        let change = try #require(queue.change(id: StorePageContentFixtures.changeID(.englishUS, .whatsNew)))
        #expect(change.newValue == "Theirs")
        #expect(change.alternative == nil)

        model.undoSuggestion(.whatsNew, in: .englishUS)
        #expect(model.value(.whatsNew, in: .englishUS) == "Mine")
        #expect(model.shownSuggestion(.whatsNew, in: .englishUS)?.value == "Theirs")
    }

    @Test func acceptAllAndItsUndo() async {
        let model = await loaded()
        suggest(.whatsNew, in: .englishUS, "• Weekly reflections")
        suggest(.promotionalText, in: .englishUS, "Weekly reflections are here: every Sunday.")
        #expect(model.visibleSuggestions(in: .englishUS).count == 2)

        model.acceptAllSuggestions(in: .englishUS)
        #expect(model.toast?.text == "Accepted 2 in English, waiting in Review & Push.")
        #expect(model.value(.promotionalText, in: .englishUS) == "Weekly reflections are here: every Sunday.")
        #expect(model.visibleSuggestions(in: .englishUS).isEmpty)

        model.undoLastSuggestionBatch()
        #expect(model.value(.whatsNew, in: .englishUS) == "Weekly Reflections and bug fixes.")
        #expect(model.visibleSuggestions(in: .englishUS).count == 2)
        #expect(queue.changes(for: app.id, section: .storePage).isEmpty)
        #expect(model.toast == nil)
    }

    @Test func theFilterNarrowsWhatAcceptAllTakes() async {
        let model = await loaded()
        suggest(.whatsNew, in: .englishUS, "Claude")
        suggest(.promotionalText, in: .englishUS, "Provider", source: .aiProvider)
        model.suggestionFilter = .aiProvider
        let bar = model.suggestionBar(for: .englishUS, assistant: nil)
        #expect(bar.openCount == 2)
        #expect(bar.visibleCount == 1)
        #expect(bar.assistantName == "Claude Code")
        model.acceptAllSuggestions(in: .englishUS)
        #expect(model.value(.promotionalText, in: .englishUS) == "Provider")
        #expect(model.value(.whatsNew, in: .englishUS) == "Weekly Reflections and bug fixes.")
    }

    @Test func acceptingEverywhereTakesEveryLanguage() async {
        let model = await loaded()
        suggest(.whatsNew, in: .englishUS, "English")
        suggest(.whatsNew, in: .german, "Deutsch")
        let germanBefore = model.visibleSuggestions(in: .german).count
        #expect(model.suggestionBar(for: .englishUS, assistant: nil).otherScopesCount == germanBefore)
        model.acceptAllLanguages(withoutAsking: true)
        #expect(model.value(.whatsNew, in: .german) == "Deutsch")
        #expect(model.totalSuggestionCount == 0)
    }

    @Test func useAndEditAsksForFocus() async {
        let model = await loaded()
        model.useAndEditSuggestion(suggest(.subtitle, in: .englishUS, "Private diary, mood & prompts"))
        #expect(model.focusRequest == ListingFieldKey(.englishUS, .subtitle))
        #expect(model.provenance(.subtitle, in: .englishUS)?.isForEditing == true)
        #expect(model.toast?.text == "Copied into the field. Your edit goes to Review & Push.")
        #expect(model.toast?.canUndo == true)
    }

    @Test func onlyFieldsWithSuggestionsOrChanges() async {
        let model = await loaded()
        suggest(.whatsNew, in: .englishUS, "New")
        model.edit(.keywords, in: .englishUS, to: "diary,mood")
        model.showsOnlySuggestedFields = true
        #expect(model.editorFields(in: .englishUS) == [.keywords, .whatsNew])
    }

    @Test func dismissingAndRestoring() async {
        let model = await loaded()
        suggest(.whatsNew, in: .englishUS, "New")
        model.dismissAllSuggestions(in: .englishUS)
        #expect(model.visibleSuggestions(in: .englishUS).isEmpty)
        #expect(model.suggestionBar(for: .englishUS, assistant: nil).dismissedCount == 1)
        model.restoreDismissedSuggestions(in: .englishUS)
        #expect(model.visibleSuggestions(in: .englishUS).count == 1)
    }

    // MARK: - While Apple has the version

    /// The bar's count and the one that comes back are the same, with the
    /// built-in checks in both; until then nothing shows or is accepted.
    @Test func whileAppleHasTheVersionTheBarCountsWhatComesBack() async {
        let versions = StoreVersionStore(queue: queue)
        store.follow(versions)
        suggest(.whatsNew, in: .englishUS, "• Weekly reflections")
        let services = FakeStorePageServices(contents: [Self.content(.inReview), StorePageContentFixtures.live])
        let model = StorePageViewModel(app: app, services: services, queue: queue, versions: versions, suggestions: store)
        await model.load()

        #expect(model.totalSuggestionCount == 0)
        #expect(model.shownSuggestion(.supportURL, in: .german) == nil)
        #expect(store.toReview(for: app.id, area: .storePage).isEmpty)
        let waiting = model.waitingSuggestionCount
        // Claude Code's one and German's empty URLs.
        #expect(waiting > 1)

        services.contents["v2"] = Self.content(.developerRejected)
        await model.load()
        #expect(model.waitingSuggestionCount == 0)
        #expect(model.totalSuggestionCount == waiting)
        #expect(store.toReview(for: app.id, area: .storePage).count == waiting)
    }

    /// A text the version already has isn't waiting to be suggested.
    @Test func whatTheSentVersionHoldsIsntCounted() async {
        let versions = StoreVersionStore(queue: queue)
        store.follow(versions)
        let services = FakeStorePageServices(contents: [Self.content(.waitingForReview), StorePageContentFixtures.live])
        let model = StorePageViewModel(app: app, services: services, queue: queue, versions: versions, suggestions: store)
        await model.load()
        let before = model.waitingSuggestionCount
        suggest(.description, in: .englishUS, StorePageFixtures.englishTexts[.description] ?? "")
        #expect(model.waitingSuggestionCount == before)
    }

    /// No count that changes once the first read's checks have run.
    @Test func theFirstReadIsCheckingUntilItsChecksRan() async {
        let services = FakeStorePageServices()
        let model = StorePageViewModel(app: app, services: services, queue: queue, suggestions: store)
        #expect(model.isCheckingSuggestions)
        await model.load()
        #expect(!model.isCheckingSuggestions)
        // Read before on this Mac: what's kept is the whole count.
        #expect(!StorePageViewModel(app: app, services: services, queue: queue, suggestions: store).isCheckingSuggestions)
        let failing = FakeStorePageServices()
        failing.error = URLError(.notConnectedToInternet)
        let offline = StorePageViewModel(app: app, services: failing, queue: queue, suggestions: FieldSuggestionStore())
        await offline.load()
        #expect(!offline.isCheckingSuggestions)
    }

    private static func content(_ state: ListingVersionState) -> StorePageContent {
        let version = StorePageVersion(id: "v2", listingVersion: ListingVersion("2.0", state: state), platform: "IOS")
        var content = StorePageContentFixtures.content(version: version, ids: StorePageContentFixtures.ids)
        content.versions = [version, StorePageContentFixtures.liveVersion]
        return content
    }

    @Test func askingOpensTheFirstLanguageWithSuggestions() async {
        let model = await loaded()
        model.dismissAllSuggestions(in: .englishUS)
        suggest(.whatsNew, in: .german, "Deutsch")
        #expect(StorePageViewModel.handles(.askForSuggestions(.storePage)))
        #expect(!StorePageViewModel.handles(.askForSuggestions(.appInformation)))
        model.handle(.askForSuggestions(.storePage))
        #expect(model.editorLocale == .german)
        #expect(model.requestsAsk)
    }
}
