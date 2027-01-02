//
//  LicenseAgreementLoaderTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The one read of the license agreement, which App Information and App
/// Review's checks share: the agreement, then its countries; no agreement
/// is Apple's standard one.
@Suite("License agreement · read")
struct LicenseAgreementLoaderTests {
    private typealias Canned = AppInformationCannedResponses
    private let agreementRoute = "/v1/apps/0450000001/endUserLicenseAgreement"
    private let countriesRoute = "/v1/endUserLicenseAgreements/eula-1/territories"

    private func loader(_ transport: FakeHTTPTransport) -> LicenseAgreementLoader {
        var client = AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport)
        client.readRetry = .never
        return LicenseAgreementLoader(client: client)
    }

    @Test func yourOwnComesWithItsCountries() async throws {
        let transport = FakeHTTPTransport([], routes: [
            (agreementRoute, Canned.single(#"{"type":"endUserLicenseAgreements","id":"eula-1","attributes":{"agreementText":"Our terms."}}"#)),
            (countriesRoute, Canned.page([
                #"{"type":"territories","id":"USA","attributes":{"currency":"USD"}}"#, #"{"type":"territories","id":"BRA","attributes":{"currency":"BRL"}}"#,
            ])),
        ])
        let content = try await loader(transport).content(appID: "0450000001")
        #expect(content == LicenseAgreementContent(id: "eula-1", custom: CustomLicenseAgreement(text: "Our terms.", territoryIDs: ["USA", "BRA"])))
        #expect(transport.requests.allSatisfy { $0.httpMethod == "GET" })
    }

    @Test func noneIsApples() async throws {
        let missing = FakeHTTPTransport([], routes: [(agreementRoute, Canned.notFound)])
        #expect(try await loader(missing).content(appID: "0450000001") == .standard)
        let null = FakeHTTPTransport([], routes: [(agreementRoute, CannedHTTPResponse(body: #"{"data":null}"#))])
        #expect(try await loader(null).content(appID: "0450000001") == .standard)
        #expect(null.requests.count == 1)
    }

    @Test func aRefusalIsntApplesAgreement() async {
        let transport = FakeHTTPTransport([], routes: [(agreementRoute, CannedHTTPResponse(statusCode: 403, body: #"{"errors":[]}"#))])
        await #expect(throws: (any Error).self) { try await loader(transport).content(appID: "0450000001") }
    }
}
