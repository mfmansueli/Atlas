//
//  AppInformationVersionTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// General and App Review with the version: General is locked but Copyright
/// while Apple has it, and App Review's details change at any time.
@MainActor
@Suite("App Information and the version")
struct AppInformationVersionTests {
    private let queue = ChangeQueue()
    private let versions: StoreVersionStore
    private let suggestions = FieldSuggestionStore()
    private let app = DebugFixtures.lumen

    init() {
        versions = StoreVersionStore(queue: queue)
        suggestions.follow(versions)
    }

    private func model(_ phase: SampleReleasePhase, state: SampleReleaseState? = nil) async -> AppInformationViewModel {
        var services = SampleAppInformationServices()
        services.releaseState = state ?? SampleReleaseState(phase)
        let model = AppInformationViewModel(app: app, services: services, queue: queue, versions: versions, suggestions: suggestions)
        await model.load()
        return model
    }

    // MARK: - General

    /// Apple takes the copyright at any time, whatever the design says.
    @Test(arguments: [SampleReleasePhase.waiting, .review, .accepted, .pending, .processing])
    func whileAppleHasItOnlyCopyrightChanges(phase: SampleReleasePhase) async throws {
        let model = await model(phase)
        let context = try #require(model.sentContext(on: .general))
        #expect(context.nextNumber == "1.4")
        #expect(model.content?.canEditCopyright == true)
        model.setCopyright("© 2027 Northpier Studio")
        #expect(queue.changes.count == 1)
        // The version is Apple's: nothing is made or started for it.
        #expect(queue.drafts.isEmpty)
    }

    @Test func theOtherPagesHaveNoBar() async {
        let model = await model(.review)
        for page in AppInformationPage.allCases where page != .general {
            #expect(model.sentContext(on: page) == nil)
        }
    }

    @Test func generalsSuggestionsWaitAndAreCounted() async {
        suggestions.add(
            appID: app.id, target: .appInformation(.secondaryCategory), value: "PRODUCTIVITY", reason: "", source: .assistant(client: "Claude Code")
        )
        // The field already says this one: it counts nowhere.
        suggestions.add(
            appID: app.id, target: .appInformation(.copyright), value: SampleAppInformationContent.general.copyright, reason: "",
            source: .assistant(client: "Claude Code")
        )
        let state = SampleReleaseState(.review)
        let model = await model(.review, state: state)
        #expect(model.waitingSuggestionCount(on: .general) == 1)
        #expect(model.waitingSuggestionCount(on: .appReview) == 0)

        state.phase = .rejected
        await model.loadContent()
        #expect(model.waitingSuggestionCount(on: .general) == 0)
        #expect(model.sentContext(on: .general) == nil)
    }

    // MARK: - App Review

    @Test(arguments: [SampleReleasePhase.prepare, .waiting, .review, .pending, .notStarted, .phased])
    func appReviewsDetailsChangeAtAnyTime(phase: SampleReleasePhase) async throws {
        let model = await model(phase)
        #expect(model.isReviewEditable)
        model.setReviewText("Sign in as demo.", for: .notes)
        let change = try #require(queue.changes.first)
        #expect(queue.changes.count == 1)
        #expect(change.requests.first?.method == .patch)
        #expect(queue.drafts.isEmpty, "Details for App Review start no version")
    }

    /// On a live app with nothing after it they're the live version's.
    @Test func withoutANextVersionTheyreTheLiveOnes() async {
        let model = await model(.notStarted)
        model.setReviewText("Sign in as demo.", for: .notes)
        #expect(queue.changes.first?.requests.first?.path == "/v1/appStoreReviewDetails/lumen-review-13")
    }

    /// App Review reads the next version's: once it's started, what waits
    /// for the live one goes with it.
    @Test func startingTheNextVersionTakesThemAlong() async throws {
        let model = await model(.notStarted)
        model.setReviewText("Sign in as demo.", for: .notes)
        versions.startNextVersion(for: app.id)
        model.versionsDidChange()

        let notes = try #require(queue.changes.first { $0.newValue == "Sign in as demo." })
        let version = try #require(versions.context(for: app.id)?.next.local)
        #expect(notes.requests.first?.path == "/v1/appStoreReviewDetails/\(version.reviewDetailToken)")
        #expect(notes.dependsOn != nil)
        #expect(!queue.changes.contains { $0.requests.first?.path == "/v1/appStoreReviewDetails/lumen-review-13" })
        #expect(model.review?.notes == "Sign in as demo.")
        // Again, nothing moves twice.
        let ids = queue.changes.map(\.id)
        model.versionsDidChange()
        #expect(queue.changes.map(\.id) == ids)
    }
}
#endif
