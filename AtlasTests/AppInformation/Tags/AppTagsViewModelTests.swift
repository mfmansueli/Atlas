//
//  AppTagsViewModelTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The App Tags page on Lumen's sample tags: the switches, Undo, the last
/// one shown, suggestions with their counts, and Accept All.
@MainActor
@Suite("App Tags page")
struct AppTagsViewModelTests {
    private let queue = ChangeQueue()
    private let store = FieldSuggestionStore()
    private let app = StoreApp(id: DebugFixtures.AppID.lumen, name: "Lumen Journal", bundleID: "dev.example.lumen", sku: nil, primaryLocale: "en-US")

    private func loaded(_ tags: [AppTag] = SampleAppInformationContent.tags, error: AppStoreConnectError? = nil) async -> AppInformationViewModel {
        var services = SampleAppInformationServices()
        services.lumenTags = tags
        services.tagsError = error
        let viewModel = AppInformationViewModel(app: app, services: services, queue: queue, suggestions: store)
        await viewModel.load()
        return viewModel
    }

    private func suggest(_ value: String = AppInformationSuggestionSlot.hidden, _ names: String...) {
        for name in names {
            store.add(
                appID: app.id, target: AppInformationSuggestionSlot.appTag(name).target, value: value, reason: "Lumen has none of it.",
                source: .assistant(client: "Claude Code")
            )
        }
    }

    private func row(_ name: String, in viewModel: AppInformationViewModel) throws -> AppTag {
        try #require(viewModel.tagsTable?.row(named: name))
    }

    private var tagChanges: [PendingChange] { queue.changes(for: app.id).filter { $0.appTag != nil } }

    // MARK: - By hand

    @Test func hidingOneQueuesItAndSaysSo() async throws {
        let vm = await loaded()
        #expect(vm.tagsSummary == "5 tags")
        #expect(vm.pageStatus(for: .appTags).text == "5 shown")
        try vm.setTag(row("Meditation", in: vm), shown: false)

        #expect(tagChanges.map(\.title) == ["Hide Meditation in the United States"])
        #expect(vm.suggestionToast?.text == "Meditation will be hidden. Nothing is sent yet.")
        #expect(vm.suggestionToast?.canUndo == true)
        #expect(vm.tagsSummary == "4 of 5 shown")
        #expect(vm.pageStatus(for: .appTags).text == "4 shown")
        let meditation = try row("Meditation", in: vm)
        #expect(!meditation.isShown)
        #expect(vm.isTagPending(meditation))
    }

    @Test func undoAndSwitchingBackLeaveNothingQueued() async throws {
        let vm = await loaded()
        try vm.setTag(row("Meditation", in: vm), shown: false)
        vm.undoLastSuggestionBatch()
        #expect(tagChanges.isEmpty)

        try vm.setTag(row("Meditation", in: vm), shown: false)
        try vm.setTag(row("Meditation", in: vm), shown: true)
        #expect(tagChanges.isEmpty)
        #expect(vm.suggestionToast == nil)
        #expect(vm.tagsSummary == "5 tags")
    }

    @Test func theLastOneShownIsLocked() async throws {
        let vm = await loaded(SampleAppInformationContent.oneShownTag)
        let journaling = try row("Journaling", in: vm)
        #expect(vm.isLastShown(journaling))
        #expect(vm.tagsSummary == "1 of 3 shown")
        vm.setTag(journaling, shown: false)
        #expect(tagChanges.isEmpty)
        #expect(AppTagCopy.accessibilityText(journaling, isLast: true) == "Journaling, shown. The last tag can’t be hidden")
        #expect(try AppTagCopy.accessibilityText(row("Meditation", in: vm), isLast: false) == "Meditation, hidden on the App Store")
    }

    // MARK: - Suggestions

    @Test func aSuggestedTagComesFirstAndCounts() async throws {
        let vm = await loaded()
        suggest(AppInformationSuggestionSlot.hidden, "Daily Prompts")
        vm.refreshSuggestions()
        #expect(vm.tagRows.first?.name == "Daily Prompts")
        #expect(vm.suggestionCount(on: .appTags) == 1)
        #expect(vm.pageStatus(for: .appTags).text == "1 suggested")
        #expect(store.toReview(for: app.id, area: .appInformation).contains { $0.target.field == "Daily Prompts" })

        let suggestion = try #require(vm.shownSuggestion(.appTag("Daily Prompts")))
        vm.acceptSuggestion(suggestion)
        #expect(tagChanges.first?.source == .assistant(client: "Claude Code"))
        #expect(vm.suggestionToast?.text == "Daily Prompts will be hidden. Nothing is sent yet.")
        #expect(vm.tagRows.first?.name == "Daily Prompts", "It stays where it was accepted")
    }

    @Test func acceptAllNeverHidesThemAll() async {
        let vm = await loaded()
        suggest(AppInformationSuggestionSlot.hidden, "Meditation", "Journaling", "Mood Tracking", "Daily Prompts", "Private Notes")
        vm.refreshSuggestions()
        #expect(vm.suggestionCount(on: .appTags) == 4)
        vm.acceptSuggestions(onPage: .appTags)
        #expect(tagChanges.count == 4)
        #expect(tagChanges.allSatisfy { !$0.isBlocked })
        #expect(vm.tagsTable?.shown.count == 1)
        #expect(vm.suggestionCount(on: .appTags) == 0)
        #expect(!store.toReview(for: app.id, area: .appInformation).contains { $0.target.scope.page == .appTags }, "The badge doesn't count it either")
    }

    @Test func aHideOfTheLastOneIsNeverOffered() async {
        let vm = await loaded(SampleAppInformationContent.oneShownTag)
        suggest(AppInformationSuggestionSlot.hidden, "Journaling")
        suggest(AppInformationSuggestionSlot.shown, "Mood Tracking")
        vm.refreshSuggestions()
        #expect(vm.shownSuggestion(.appTag("Journaling")) == nil)
        #expect(vm.shownSuggestion(.appTag("Mood Tracking"))?.value == AppInformationSuggestionSlot.shown)
    }

    // MARK: - Loading

    @Test func noTagsHaveNoCount() async {
        let vm = await loaded([])
        #expect(vm.tagsSummary == nil)
        #expect(vm.pageStatus(for: .appTags).text == "None yet")
    }

    @Test func aFailureLeavesTheOtherPages() async {
        let vm = await loaded(error: .server(statusCode: 500, code: "UNEXPECTED_ERROR", detail: "An unexpected error occurred."))
        guard case .failed = vm.tags else {
            Issue.record("expected failed, got \(vm.tags)")
            return
        }
        #expect(vm.tagsErrorLine?.contains("/v1/apps/\(app.id)/appTags") == true)
        #expect(vm.isLoaded)
        #expect(vm.pageStatus(for: .appTags).state == .failed)
        #expect(vm.tagRows.isEmpty)
    }
}
#endif
