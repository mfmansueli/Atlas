//
//  AppleReviewSummaryReadingTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// `GET /v1/apps/{id}/customerReviewSummarizations`: one request for every
/// country, and what's read from Apple's answer.
@MainActor
@Suite("Reviews · reading Apple's summaries")
struct AppleReviewSummaryReadingTests {
    private static let page = CannedHTTPResponse(body: #"""
    {"data":[
      {"type":"customerReviewSummarizations","id":"s1",
       "attributes":{"createdDate":"2026-11-14T10:00:00Z","locale":"de-DE","platform":"IOS",
         "text":" Viele loben die ruhige Gestaltung und die täglichen Fragen der App. "},
       "relationships":{"territory":{"data":{"type":"territories","id":"DEU"}}}},
      {"type":"customerReviewSummarizations","id":"empty",
       "attributes":{"createdDate":"2026-11-14T10:00:00Z","locale":"en-US","platform":"IOS","text":""},
       "relationships":{"territory":{"data":{"type":"territories","id":"USA"}}}},
      {"type":"customerReviewSummarizations","id":"nowhere",
       "attributes":{"createdDate":"2026-11-14T10:00:00Z","locale":"en-US","platform":"IOS","text":"Reviewers like the calm design."}}
    ],"links":{"self":"https://api.appstoreconnect.apple.com/v1/apps/0450000001/customerReviewSummarizations"}}
    """#)

    private func services(_ transport: FakeHTTPTransport) -> LiveReviewsServices {
        var client = AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport)
        client.readRetry = .never
        return LiveReviewsServices(client: client, translator: FakeReviewTranslator())
    }

    @Test func everyCountryComesInOneRequestWithThePlatformsNamed() async throws {
        let transport = FakeHTTPTransport([Self.page])
        let summaries = try await services(transport).appleSummaries(for: ReviewsTestData.app)
        #expect(transport.requests.count == 1)
        let request = try #require(transport.requests.first)
        #expect(request.httpMethod == "GET")
        #expect(request.url?.path() == "/v1/apps/0450000001/customerReviewSummarizations")
        let items = request.url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false)?.queryItems } ?? []
        let query = Dictionary(items.map { ($0.name, $0.value ?? "") }) { first, _ in first }
        #expect(query["filter[platform]"] == "IOS,MAC_OS,TV_OS,VISION_OS")
        #expect(query["filter[territory]"] == nil)
        #expect(query["include"] == "territory")

        #expect(summaries.map(\.id) == ["s1"], "without a text or a country there's nothing to show")
        #expect(summaries[0].territory == "DE")
        #expect(summaries[0].territoryName == "Germany")
        #expect(summaries[0].languageCode == "de")
        #expect(summaries[0].text == "Viele loben die ruhige Gestaltung und die täglichen Fragen der App.")
        #expect(summaries[0].date == AppStoreConnectDate.date("2026-11-14T10:00:00Z"))
        #expect(summaries[0].translation == nil)
    }

    @Test func aRefusalIsThrownForTheStoreToKeepQuiet() async {
        let transport = FakeHTTPTransport([CannedHTTPResponse(statusCode: 403, body: "{}")])
        await #expect(throws: AppStoreConnectError.self) { try await services(transport).appleSummaries(for: ReviewsTestData.app) }
    }
}
