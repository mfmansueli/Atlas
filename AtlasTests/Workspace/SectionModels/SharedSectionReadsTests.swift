//
//  SharedSectionReadsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Opening an app and going through its sections asks Apple once for what
/// they share: the versions, the app infos and their texts.
@MainActor
@Suite("Sections · shared reads", .timeLimit(.minutes(5)))
struct SharedSectionReadsTests {
    private typealias Canned = AppInformationCannedResponses
    private let app = AppInformationTestSupport.app

    private func client(_ transport: FakeHTTPTransport) -> AppStoreConnectClient {
        var client = AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport)
        client.now = { Date(timeIntervalSince1970: 1_800_000_000) }
        client.readRetry = .never
        return client
    }

    private func transport() -> FakeHTTPTransport {
        let empty = CannedHTTPResponse(body: #"{"data":[]}"#)
        return FakeHTTPTransport([], routes: Canned.routes() + [("/v", empty)])
    }

    /// What the sections read of the app's versions, infos and texts, with
    /// the services the window gives them.
    private func visitEverySection(_ client: AppStoreConnectClient) async {
        let storePage = LiveStorePageServices(client: client)
        let information = LiveAppInformationServices(
            client: client, notes: InMemoryAppInformationNotesStore(), privacy: InMemoryPrivacyWorksheetStore(), secrets: InMemorySecretStore()
        )
        // The sidebar's numbers, then Overview, Screenshots and Analytics.
        for _ in 0..<4 {
            _ = try? await storePage.content(for: app, versionID: nil)
        }
        _ = try? await information.summary(for: app)
        _ = try? await storePage.pages(for: app, platform: nil)
        let page = AppInformationViewModel(app: app, services: information, queue: ChangeQueue())
        await page.load()
        await page.privacy.loadURLs()
        _ = try? await LiveProductPagesServices(client: client).pages(for: app)
        _ = try? await LiveReviewsServices(client: client).currentVersion(for: app)
        _ = await LiveNominationsServices(client: client).context(for: app)
    }

    private func shared(_ transport: FakeHTTPTransport) -> [String: Int] {
        let endpoints = ["appStoreVersions", "appInfos", "appInfoLocalizations", "appStoreVersionLocalizations"]
        let paths = transport.requests.compactMap { $0.url?.path() }.filter { path in endpoints.contains { path.hasSuffix("/\($0)") } }
        return Dictionary(paths.map { ($0, 1) }, uniquingKeysWith: +)
    }

    @Test func whatSectionsShareIsAskedOnce() async {
        let transport = transport()
        await visitEverySection(client(transport).sharingReads)
        let asked = shared(transport)
        // Both versions' texts: the next one's and the one's on the App Store.
        #expect(Set(asked.keys) == [
            "/v1/apps/0450000001/appStoreVersions", "/v1/apps/0450000001/appInfos",
            "/v1/appInfos/info-next/appInfoLocalizations", "/v1/appInfos/info-live/appInfoLocalizations",
            "/v1/appStoreVersions/v14/appStoreVersionLocalizations", "/v1/appStoreVersions/v13/appStoreVersionLocalizations",
        ])
        #expect(asked.values.allSatisfy { $0 == 1 }, "\(asked)")
    }

    @Test func withoutSharingEachSectionAsksAgain() async {
        let transport = transport()
        await visitEverySection(client(transport))
        #expect(shared(transport)["/v1/apps/0450000001/appStoreVersions", default: 0] > 5)
    }

    /// Look for Improvements and App Review's checks start from what the
    /// sections read a moment ago.
    @Test func theChecksAskForNoRatingOrCountryAgain() async {
        let transport = transport()
        let services = WorkspaceServices.live(client: client(transport)).sharingReads
        _ = await ReviewRiskSharedContent.load(app, services: services)
        _ = try? await services.pricing.catalog(for: app)
        _ = await ReviewRiskSharedContent.load(app, services: services)
        let endpoints = ["ageRatingDeclaration", "territoryAgeRatings", "appEncryptionDeclarations", "appAvailabilityV2", "appInfos", "appStoreVersions"]
        for endpoint in endpoints {
            let paths = transport.requests.compactMap { $0.url?.path() }.filter { $0.hasSuffix("/\(endpoint)") }
            #expect(paths.count == Set(paths).count, "\(endpoint) was asked twice: \(paths)")
        }
    }

    /// After a push the sections that read again share their new reads.
    @Test func afterAWriteTheyreAskedOnceMore() async throws {
        let transport = transport()
        let client = client(transport)
        await visitEverySection(client.sharingReads)
        _ = try await client.send(PushRequest(method: .patch, path: "/v1/appInfoLocalizations/loc-en"))
        await visitEverySection(client.sharingReads)
        #expect(shared(transport).values.allSatisfy { $0 == 2 })
    }
}
