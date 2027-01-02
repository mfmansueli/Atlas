//
//  AppTagsContentLoaderTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Reading the tags: every page, without what Apple deprecates, and the
/// English (U.S.) name and subtitle for the preview when they can be read.
@MainActor
@Suite("App Tags reading")
struct AppTagsContentLoaderTests {
    private typealias Support = AppTagsTestSupport

    private func content(_ transport: FakeHTTPTransport, appInfoID: String? = "info-next") async throws -> AppTagsContent {
        try await AppTagsContentLoader(client: AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport))
            .content(for: AppInformationTestSupport.app, appInfoID: appInfoID)
    }

    private let texts = CannedHTTPResponse(body: #"""
    {"data":[{"type":"appInfoLocalizations","id":"l0","attributes":{"locale":"de-DE","name":"Lumen — Tagebuch","subtitle":"Stimmung & Fragen"}},
    {"type":"appInfoLocalizations","id":"l1","attributes":{"locale":"en-US","name":"Lumen — Daily Journal","subtitle":"Mood journal & prompts"}}]}
    """#)

    @Test func everyPageAndTheTextsForThePreview() async throws {
        let next = "https://api.appstoreconnect.apple.com/v1/apps/\(Support.appID)/appTags?cursor=2"
        let hidden = Support.tag("t2", "Journaling", shown: false)
        let transport = FakeHTTPTransport([
            .init(body: Support.page([Support.meditation], next: next)), .init(body: Support.page([hidden])), texts,
        ])
        let content = try await content(transport)
        #expect(content.tags == [Support.meditation, hidden])
        #expect(content.storeName == "Lumen — Daily Journal")
        #expect(content.subtitle == "Mood journal & prompts")

        let first = try #require(transport.requests.first?.url)
        #expect(first.path() == "/v1/apps/\(Support.appID)/appTags")
        let query = try #require(URLComponents(url: first, resolvingAgainstBaseURL: false)?.queryItems)
        #expect(query.contains(URLQueryItem(name: "fields[appTags]", value: "name,visibleInAppStore")))
        #expect(!first.absoluteString.contains("territories"), "Apple deprecates it")
        #expect(transport.requests.allSatisfy { $0.httpMethod == "GET" })
        // The Store Page's own request, so either can use the other's answer.
        #expect(transport.requests.last?.url?.absoluteString.hasSuffix("/v1/appInfos/info-next/appInfoLocalizations?limit=200") == true)
    }

    @Test func withoutTheTextsTheTagsStillShow() async throws {
        let content = try await content(FakeHTTPTransport([.init(body: Support.page([Support.meditation])), .init(statusCode: 500, body: "{}")]))
        #expect(content.tags == [Support.meditation])
        #expect(content.storeName == nil)
    }

    @Test func noTagsNeedNoTexts() async throws {
        let transport = FakeHTTPTransport([.init(body: #"{"data":[]}"#)])
        #expect(try await content(transport).tags.isEmpty)
        #expect(transport.requests.count == 1)
    }

    @Test func aRefusalIsThrown() async {
        await #expect(throws: AppStoreConnectError.self) {
            try await content(FakeHTTPTransport([.init(statusCode: 403, body: "{}")]))
        }
    }
}
