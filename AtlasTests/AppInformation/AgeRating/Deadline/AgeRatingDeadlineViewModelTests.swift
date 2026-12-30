//
//  AgeRatingDeadlineViewModelTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The date on App Information's own page and card, in the reader the
/// sidebar and the menu bar use, and queued answers that follow the version.
@MainActor
@Suite("Age rating · Apple’s date around the app")
struct AgeRatingDeadlineViewModelTests {
    private let queue = ChangeQueue()
    private let app = StoreApp(id: DebugFixtures.AppID.lumen, name: "Lumen Journal", bundleID: "dev.example.lumen", sku: nil, primaryLocale: "en-US")
    private let now = AgeRatingDeadlineTests.day(12, 30, 2026)

    private func loaded() async -> AppInformationViewModel {
        var services = SampleAppInformationServices()
        services.lumenContent = SampleAppInformationContent.ageRatingDue
        let viewModel = AppInformationViewModel(app: app, services: services, queue: queue)
        viewModel.now = { [now] in now }
        await viewModel.load()
        return viewModel
    }

    @Test func theCardSaysTheDayUntilBothAreQueued() async {
        let viewModel = await loaded()
        #expect(viewModel.pageStatus(for: .ageRating).text == "2 due by \(AgeRatingDeadline.lastDay().formatted(.dateTime.month(.abbreviated).day()))")
        #expect(viewModel.pageStatus(for: .ageRating).tone == .warning)
        #expect(!viewModel.hasAnswer(.sharedLocation))
        viewModel.setAnswer(.negative, for: .sharedLocation)
        #expect(viewModel.hasAnswer(.sharedLocation))
        #expect(queue.changes.map(\.newValue) == ["No"], "No is an answer too")
        #expect(viewModel.ageRatingDeadline()?.open == [.datingAndRelationships])
        viewModel.setAnswer(.negative, for: .datingAndRelationships)
        #expect(viewModel.ageRatingDeadline() == nil)
    }

    @Test func theReaderUsesTheSummaryBeforeThePageIsRead() async {
        var services = WorkspaceServices.debug
        var information = SampleAppInformationServices()
        information.lumenContent = SampleAppInformationContent.ageRatingDue
        services.appInformation = information
        let summaries = AppSummaryStore(services: services)
        await summaries.load(app)
        let reader = AgeRatingDeadlineReader(summaries: summaries, queue: queue, now: { [now] in now })
        #expect(reader.deadline(for: app.id)?.count == 2)
        // An answer waiting in Review & Push is given.
        let builder = AppInformationChangeBuilder(
            appID: app.id, ids: AppInformationResourceIDs(appID: app.id, appInfoID: "info", ageRatingDeclarationID: "age"), versionString: nil
        )
        if let change = builder.ageAnswerChange(.sharedLocation, from: AgeRatingValues(), to: .negative) { queue.upsert(change) }
        #expect(reader.deadline(for: app.id)?.open == [.datingAndRelationships])
        summaries.didAnswerAgeRating([.datingAndRelationships], for: app.id)
        #expect(reader.deadline(for: app.id) == nil)
        #expect(reader.deadline(for: "another") == nil)
    }

    /// Each version's app info has its own questionnaire.
    @Test func queuedAnswersFollowTheNextVersionsQuestionnaire() async throws {
        let old = AppInformationChangeBuilder(
            appID: app.id, ids: AppInformationResourceIDs(appID: app.id, appInfoID: "live", ageRatingDeclarationID: "live-age"), versionString: "1.3"
        )
        try queue.upsert(#require(old.ageAnswerChange(.sharedLocation, from: AgeRatingValues(), to: .affirmative)))
        let viewModel = await loaded()
        let change = try #require(queue.changes.first)
        #expect(queue.changes.count == 1)
        #expect(change.requests.first?.path == "/v1/ageRatingDeclarations/\(SampleAppInformationContent.ageRatingDeclarationID)")
        #expect(viewModel.ageRating?.answers[.sharedLocation] == .affirmative)
    }
}
#endif
