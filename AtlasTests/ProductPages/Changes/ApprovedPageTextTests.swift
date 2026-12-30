//
//  ApprovedPageTextTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Audit 19: a page's promotional text and keywords change on the approved
/// version, without a review; a link, a new language or Apple's refusal
/// still make a new version, which gets everything.
@MainActor
@Suite("Custom Product Pages · texts of an approved page")
struct ApprovedPageTextTests {
    private static let versions = Data(#"""
    {"data":[{"type":"appCustomProductPageVersions","id":"pv1","attributes":{"version":"1","state":"APPROVED"}}]}
    """#.utf8)
    private static func languages(_ id: String) -> Data {
        Data(#"{"data":[{"type":"appCustomProductPageLocalizations","id":"\#(id)","attributes":{"locale":"en-US"}}]}"#.utf8)
    }

    private static let created = Data(#"{"data":{"type":"appCustomProductPageVersions","id":"pv2"}}"#.utf8)
    private static let newLanguage = Data(#"{"data":{"type":"appCustomProductPageLocalizations","id":"next-de"}}"#.utf8)

    private func write(_ locale: String = "en-US", link: String? = nil, keywords: [String] = []) -> ProductPageLocaleWrite {
        ProductPageLocaleWrite(.init(pageID: "p1", deepLink: link, locale: locale, promotionalText: "Start with one line.", addKeywords: keywords))
    }

    private func transport(for write: ProductPageLocaleWrite, failures: [String: any Error] = [:]) -> FakePushTransport {
        FakePushTransport(
            failures: failures,
            remote: [
                write.versionsPath: Self.versions, write.localizationsPath(versionID: "pv1"): Self.languages("loc-en"),
                write.localizationsPath(versionID: "pv2"): Self.languages("next-en"),
            ],
            responses: ["/v1/appCustomProductPageVersions": Self.created, "/v1/appCustomProductPageLocalizations": Self.newLanguage]
        )
    }

    private func paths(_ transport: FakePushTransport) -> [String] {
        transport.sent.map { "\($0.method.rawValue) \($0.path)" }
    }

    @Test func textsAndKeywordsGoOnTheApprovedVersion() async throws {
        let write = write(keywords: ["journal"])
        let transport = transport(for: write)
        let result = try await write.send(via: transport, knownVersionID: nil)
        #expect(result.isOnApproved)
        #expect(result.versionID == "pv1")
        #expect(result.localizationID == "loc-en")
        #expect(paths(transport) == [
            "PATCH /v1/appCustomProductPageLocalizations/loc-en",
            "POST /v1/appCustomProductPageLocalizations/loc-en/relationships/searchKeywords",
        ])
    }

    @Test func aLinkOrANewLanguageMakesANewVersion() async throws {
        for write in [write(link: "https://lumen.app/today"), write("de-DE")] {
            let transport = transport(for: write)
            let result = try await write.send(via: transport, knownVersionID: nil)
            #expect(!result.isOnApproved)
            #expect(result.versionID == "pv2")
            #expect(paths(transport).first == "POST /v1/appCustomProductPageVersions")
        }
    }

    @Test func whatAppleRefusesOnItGoesOnANewVersion() async throws {
        let write = write(keywords: ["journal"])
        let refused = AppStoreConnectError.rejected(statusCode: 409, code: "STATE_ERROR", detail: "Keywords can't change in this state.")
        let transport = transport(for: write, failures: ["/appCustomProductPageLocalizations/loc-en": refused])
        let result = try await write.send(via: transport, knownVersionID: nil)
        #expect(!result.isOnApproved)
        #expect(result.versionID == "pv2")
        #expect(paths(transport) == [
            "PATCH /v1/appCustomProductPageLocalizations/loc-en",
            "POST /v1/appCustomProductPageVersions",
            "PATCH /v1/appCustomProductPageLocalizations/next-en",
            "POST /v1/appCustomProductPageLocalizations/next-en/relationships/searchKeywords",
        ])
    }

    /// Offline isn't a refusal: nothing new is made.
    @Test func aLostConnectionStops() async {
        let write = write()
        let transport = transport(for: write, failures: ["/appCustomProductPageLocalizations/loc-en": URLError(.notConnectedToInternet)])
        await #expect(throws: (any Error).self) { try await write.send(via: transport, knownVersionID: nil) }
        #expect(!paths(transport).contains("POST /v1/appCustomProductPageVersions"))
    }
}
