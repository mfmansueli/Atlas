//
//  AppInformationSaveAnswersTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The Overview's questions, saved: Age Rating goes to App Store Connect at
/// once, App Compliance stays on this Mac, and nothing waits in Review &
/// Push.
@MainActor
@Suite("App Information · save the Overview’s answers")
struct AppInformationSaveAnswersTests {
    private let queue = ChangeQueue()
    private let app = AppInformationTestSupport.app

    private func liveServices(_ transport: FakeHTTPTransport) -> LiveAppInformationServices {
        LiveAppInformationServices(
            client: AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport), notes: InMemoryAppInformationNotesStore(),
            privacy: InMemoryPrivacyWorksheetStore(), secrets: InMemorySecretStore()
        )
    }

    @Test func ageRatingAnswersAreOnePatchOfTheDeclaration() async throws {
        let transport = FakeHTTPTransport([CannedHTTPResponse(body: "{}")])
        try await liveServices(transport).saveAgeRating(
            [.socialMedia: .negative, .sharedLocation: .affirmative, .datingAndRelationships: .negative], declarationID: "age-1"
        )
        let request = try #require(transport.requests.first)
        #expect(transport.requests.count == 1)
        #expect(request.httpMethod == "PATCH")
        #expect(request.url?.path == "/v1/ageRatingDeclarations/age-1")
        let body = try #require(request.httpBody.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] })
        let attributes = (body["data"] as? [String: Any])?["attributes"] as? [String: Bool]
        #expect(attributes == ["socialMedia": false, "sharedLocation": true, "datingAndRelationships": false])
    }

    @Test func savingKeepsTheTraderStatusHereAndQueuesNothing() async throws {
        let sample = StoreApp(id: DebugFixtures.AppID.lumen, name: "Lumen Journal", bundleID: "dev.example.lumen", sku: nil, primaryLocale: "en-US")
        let viewModel = AppInformationViewModel(app: sample, services: SampleAppInformationServices(), queue: queue)
        await viewModel.load()
        let builder = OverviewQuestionBuilder(appName: "Lumen Journal")
        try await viewModel.save([
            builder.question(.socialMedia): AgeRatingAnswer.negative.rawValue, builder.question(.traderStatus): OverviewQuestion.noID,
        ])
        #expect(viewModel.content?.ageRating.answers[.socialMedia] == .negative)
        #expect(viewModel.notes.compliance.trader == .nonTrader)
        #expect(viewModel.complianceReport?.state(of: .traderStatus) == .toEnter, "Apple's API doesn't take it")
        #expect(queue.changes.isEmpty)
    }

    @Test func nothingIsKeptBeforeThePageWasRead() async {
        let viewModel = AppInformationViewModel(app: app, services: SampleAppInformationServices(), queue: queue)
        let question = OverviewQuestionBuilder(appName: "Lumen").question(.socialMedia)
        await #expect(throws: AppStoreConnectError.self) { try await viewModel.save([question: "negative"]) }
        #expect(viewModel.content == nil)
    }
}
#endif
