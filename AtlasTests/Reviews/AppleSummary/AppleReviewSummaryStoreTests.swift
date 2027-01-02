//
//  AppleReviewSummaryStoreTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Apple's summaries on this Mac: read once a day, kept when a read fails,
/// translated once, and shown in the sidebar.
@MainActor
@Suite("Reviews · Apple's summaries")
struct AppleReviewSummaryStoreTests {
    private typealias Data = ReviewsTestData
    private typealias Fix = AppleReviewSummaryFixtures

    private func makeModel(_ services: FakeReviewsServices, store: ReviewsStore = ReviewsTestData.store()) -> ReviewsViewModel {
        let model = ReviewsViewModel(app: Data.app, store: store, services: services)
        model.now = { Data.now }
        return model
    }

    private func services(_ summaries: [AppleReviewSummary] = AppleReviewSummaryFixtures.all) -> FakeReviewsServices {
        let services = FakeReviewsServices()
        services.summaries = summaries
        return services
    }

    // MARK: - Reading

    @Test func openingReviewsReadsThemOnceADay() async {
        let services = services()
        let store = Data.store()
        let model = makeModel(services, store: store)
        await model.load()
        await model.load()
        #expect(services.summaryReads == 1)
        #expect(model.archive.appleSummaries?.count == 4)
        store.now = { Data.now.addingTimeInterval(ReviewsStore.summariesMaximumAge + 60) }
        await model.load()
        #expect(services.summaryReads == 2)
        await model.load(force: true)
        #expect(services.summaryReads == 3, "Refresh asks Apple again")
    }

    /// The hourly look at the reviews has no use for them.
    @Test func theHourlyCheckDoesntReadThem() async {
        let services = services()
        let store = ReviewsStore()
        store.now = { Data.now }
        await store.refreshIfStale(Data.app, services: services)
        #expect(services.readCursors.count == 1)
        #expect(services.summaryReads == 0)
    }

    @Test func aReadThatFailsKeepsWhatWasThereAndSaysNothing() async {
        let services = services()
        let store = Data.store()
        let model = makeModel(services, store: store)
        await model.load()
        services.summaryError = .forbidden(detail: nil)
        await model.load(force: true)
        #expect(model.archive.appleSummaries?.count == 4)
        #expect(model.errorMessage == nil)
    }

    /// A key whose role can't read them isn't asked again at each visit.
    @Test func aRefusalIsntAskedAgainRightAway() async {
        let services = services()
        services.summaryError = .forbidden(detail: nil)
        let store = Data.store()
        let model = makeModel(services, store: store)
        await model.load()
        await model.load()
        #expect(services.summaryReads == 1)
        #expect(model.archive.appleSummaries == nil)
        #expect(model.appleSummary.shown.isEmpty)
        #expect(model.errorMessage == nil)
    }

    /// Files kept before Atlas read the summaries still open.
    @Test func anArchiveWithoutThemStillOpens() throws {
        let encoder = JSONEncoder()
        let old = try encoder.encode(ReviewsArchive(reviews: Data.reviews, fetchedAt: Data.now))
        var object = try #require(JSONSerialization.jsonObject(with: old) as? [String: Any])
        object["appleSummaries"] = nil
        object["appleSummariesReadAt"] = nil
        let read = try JSONDecoder().decode(ReviewsArchive.self, from: JSONSerialization.data(withJSONObject: object))
        #expect(read.reviews.count == 6)
        #expect(read.appleSummaries == nil)
    }

    // MARK: - Translating

    @Test func eachIsTranslatedOnceIntoTheAppsLanguage() async throws {
        let services = services()
        let model = makeModel(services)
        await model.load()
        model.territoryFilter = "DE"
        let german = try #require(model.appleSummary.shown.first)
        #expect(german.translation == "[de→en] Summary DE")
        let text = model.displayText(for: german)
        #expect(text.body == "[de→en] Summary DE")
        #expect(text.note == "Translated from German")
        #expect(text.toggleTitle == "Show Original")

        model.toggleTranslation(german)
        #expect(model.displayText(for: german).body == "Summary DE")
        #expect(model.displayText(for: german).note == "Original, in German")
        #expect(model.displayText(for: german).toggleTitle == "Show Translation")

        let american = try #require(model.archive.appleSummaries?.first { $0.territory == "US" })
        #expect(american.translation == nil)
        #expect(model.displayText(for: american).note == nil)
    }

    @Test func theSameWordsKeepTheirTranslationAndNewOnesLoseIt() async {
        let services = services([Fix.summary("DE", language: "de"), Fix.summary("JP", language: "ja")])
        let store = Data.store()
        await makeModel(services, store: store).load()
        services.summaries = [Fix.summary("DE", language: "de"), Fix.summary("JP", language: "ja", text: "New words")]
        await store.refreshAppleSummaries(Data.app, services: services, force: true)
        let translations = store.archive(for: Data.app.id).appleSummaries?.map(\.translation)
        #expect(translations == ["[de→en] Summary DE", nil])
    }

    @Test func aLanguageThatNeedsADownloadIsAskedForOnce() async {
        let services = services([Fix.summary("JP", language: "ja"), Fix.summary("KR", language: "ko")])
        services.translator = FakeReviewTranslator(needsDownload: ["ja", "ko"])
        let model = makeModel(services)
        await model.load()
        #expect(model.languagesToDownload == ["ja", "ko"])
    }

    @Test func theSwitchShowsThemAsWritten() async throws {
        let services = services()
        let model = makeModel(services)
        await model.load()
        model.setTranslates(false)
        model.territoryFilter = "DE"
        let german = try #require(model.appleSummary.shown.first)
        #expect(model.displayText(for: german).body == "Summary DE")
    }
}
