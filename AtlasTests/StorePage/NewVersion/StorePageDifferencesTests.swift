//
//  StorePageDifferencesTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What the next version says differently from the App Store, field by
/// field, and Undo, which puts the App Store's text back and the suggestion
/// it came from.
@MainActor
@Suite("Store Page differences and Undo")
struct StorePageDifferencesTests {
    private typealias Fixtures = StorePageContentFixtures

    private let queue = ChangeQueue()
    private let suggestions = FieldSuggestionStore()
    private let subtitle = SuggestionTarget.storePage(.englishUS, .subtitle)

    private func makeModel(
        _ contents: [StorePageContent] = [Fixtures.liveOnly], queue: ChangeQueue? = nil, suggestions: FieldSuggestionStore? = nil
    ) async -> StorePageViewModel {
        let model = StorePageViewModel(
            app: Fixtures.app, services: FakeStorePageServices(contents: contents), queue: queue ?? self.queue, suggestions: suggestions ?? self.suggestions
        )
        await model.load()
        return model
    }

    private func suggest(_ value: String, for target: SuggestionTarget, in store: FieldSuggestionStore? = nil) -> FieldSuggestion {
        (store ?? suggestions).add(
            appID: Fixtures.app.id, target: target, value: value, reason: "9 of 10 reviews say so.", source: .assistant(client: "Claude Code")
        ).suggestion
    }

    // MARK: - What differs

    @Test func aChangedFieldShowsTheAppStoresText() async {
        let model = await makeModel()
        model.startNextVersion()
        #expect(!model.differsFromLive(.subtitle, in: .englishUS))
        model.edit(.subtitle, in: .englishUS, to: "Reflect every week")
        #expect(model.differsFromLive(.subtitle, in: .englishUS))
        #expect(model.liveText(.subtitle, in: .englishUS) == "Private notes, gentle prompts")
        // What's New is new in every version: it counts once it's written.
        #expect(!model.differsFromLive(.whatsNew, in: .englishUS))
        model.edit(.whatsNew, in: .englishUS, to: "Weekly reviews.")
        #expect(model.changedFields(in: .englishUS) == [.subtitle, .whatsNew])
        #expect(model.changedFields(in: .german).isEmpty)
        #expect(model.nextChangeCount == 2)
    }

    /// 2.0 in App Store Connect already says something else: that's a
    /// change too, though nothing is in Review & Push.
    @Test func appStoreConnectsOwnTextsCount() async {
        var next = Fixtures.editable
        next.texts[.englishUS]?[.subtitle] = "Reflect every week"
        next.texts[.englishUS]?[.whatsNew] = nil
        let model = await makeModel([next, Fixtures.live])
        #expect(queue.changes.isEmpty)
        #expect(model.changedFields(in: .englishUS) == [.subtitle])
        #expect(model.nextChangeCount == 1)
        #expect(model.canUndoChange(.subtitle, in: .englishUS))
    }

    @Test func aNewLanguagesTextsAllCount() async {
        let model = await makeModel()
        model.addLocale(.french)
        model.edit(.name, in: .french, to: "Lumen — Journal")
        #expect(model.liveText(.name, in: .french)?.isEmpty == true)
        #expect(model.changedFields(in: .french) == [.name])
    }

    // MARK: - Undo

    @Test func undoPutsTheAppStoresTextBack() async {
        let model = await makeModel()
        model.startNextVersion()
        model.edit(.subtitle, in: .englishUS, to: "Reflect every week")
        model.edit(.whatsNew, in: .englishUS, to: "Weekly reviews.")
        model.undoChange(.subtitle, in: .englishUS)
        #expect(model.value(.subtitle, in: .englishUS) == "Private notes, gentle prompts")
        model.undoChange(.whatsNew, in: .englishUS)
        #expect(model.value(.whatsNew, in: .englishUS).isEmpty)
        #expect(queue.changes.isEmpty)
        #expect(!model.canUndoChange(.whatsNew, in: .englishUS))
    }

    /// The other text is already in App Store Connect, so putting the App
    /// Store's back is a change of its own.
    @Test func undoOfAppStoreConnectsTextIsAChange() async {
        var next = Fixtures.editable
        next.texts[.englishUS]?[.subtitle] = "Reflect every week"
        let model = await makeModel([next, Fixtures.live])
        model.undoChange(.subtitle, in: .englishUS)
        let change = queue.change(id: Fixtures.changeID(.englishUS, .subtitle))
        #expect(change?.oldValue == "Reflect every week")
        #expect(change?.newValue == "Private notes, gentle prompts")
        #expect(!model.differsFromLive(.subtitle, in: .englishUS))
        // Undone too, it's App Store Connect's again.
        #expect(model.canUndoChange(.subtitle, in: .englishUS))
    }

    @Test func undoBringsTheSuggestionBack() async throws {
        let suggestion = suggest("Reflect every week", for: subtitle)
        let model = await makeModel()
        try model.acceptSuggestion(#require(model.shownSuggestion(.subtitle, in: .englishUS)))
        #expect(model.value(.subtitle, in: .englishUS) == "Reflect every week")
        #expect(model.shownSuggestion(.subtitle, in: .englishUS) == nil)

        model.undoChange(.subtitle, in: .englishUS)
        #expect(model.value(.subtitle, in: .englishUS) == "Private notes, gentle prompts")
        #expect(queue.changes.isEmpty)
        #expect(model.shownSuggestion(.subtitle, in: .englishUS)?.id == suggestion.id)
    }

    /// The same after a relaunch: what was accepted is kept with the
    /// suggestions.
    @Test func undoBringsTheSuggestionBackAfterARelaunch() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "StorePageDifferencesTests-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let launch = {
            (
                queue: ChangeQueue(
                    persistence: FileChangeQueuePersistence(url: folder.appending(path: "PendingChanges.json")),
                    drafts: FileStoreVersionDraftPersistence(url: folder.appending(path: "StoreVersionDrafts.json"))
                ),
                suggestions: FieldSuggestionStore(persistence: FileFieldSuggestionPersistence(url: folder.appending(path: "FieldSuggestions.json")))
            )
        }
        let first = launch()
        let suggestion = suggest("Reflect every week", for: subtitle, in: first.suggestions)
        let before = await makeModel(queue: first.queue, suggestions: first.suggestions)
        try before.acceptSuggestion(#require(before.shownSuggestion(.subtitle, in: .englishUS)))

        let second = launch()
        let after = await makeModel(queue: second.queue, suggestions: second.suggestions)
        #expect(after.nextValue(.subtitle, in: .englishUS) == "Reflect every week")
        #expect(after.tab == .next)
        after.undoChange(.subtitle, in: .englishUS)
        #expect(after.shownSuggestion(.subtitle, in: .englishUS)?.id == suggestion.id)
        #expect(second.queue.changes.isEmpty)
    }

    // MARK: - Suggestions before it's started

    @Test func suggestionsAreThereBeforeItsStartedAndAcceptingStartsIt() async throws {
        _ = suggest("Reflect every week", for: subtitle)
        _ = suggest("Weekly reviews.", for: .storePage(.englishUS, .whatsNew))
        // The built-in checks may add their own.
        func assistants() -> Int {
            suggestions.toReview(for: Fixtures.app.id).count { $0.source.isAssistant }
        }
        let model = await makeModel()
        #expect(model.tab == .live)
        #expect(model.context?.stage == .notStarted)
        #expect(model.suggestionCount(in: .englishUS) >= 2)
        #expect(assistants() == 2)
        #expect(queue.changes.isEmpty)

        try model.acceptSuggestion(#require(model.shownSuggestion(.subtitle, in: .englishUS)))
        #expect(model.context?.stage == .writing)
        #expect(model.tab == .next)
        #expect(queue.changes.count == 2)
        #expect(queue.changes.last?.source == .assistant(client: "Claude Code"))
        #expect(queue.drafts.first?.isRequested == false)
        #expect(assistants() == 1)
    }
}
