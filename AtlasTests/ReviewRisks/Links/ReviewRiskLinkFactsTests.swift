//
//  ReviewRiskLinkFactsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Which URLs are opened, once each, and how.
@MainActor
@Suite("Review risks · Link facts")
struct ReviewRiskLinkFactsTests {
    @Test func eachURLIsOpenedOnceMostImportantFirst() {
        let facts = ReviewRiskLinkFacts(
            supportURLs: ["de-DE": "https://lumen.example.com/hilfe", "en-US": "https://lumen.example.com/help"],
            privacyPolicyURLs: ["en-US": "https://lumen.example.com/privacy", "de-DE": "https://lumen.example.com/privacy"],
            marketingURLs: ["en-US": "https://lumen.example.com"],
            termsURLs: ["en-US": ["https://lumen.example.com/terms"]],
            locales: ["de-DE", "en-US"], primaryLocale: "en-US"
        )
        #expect(facts.urlsToProbe == [
            "https://lumen.example.com/privacy", "https://lumen.example.com/help", "https://lumen.example.com/hilfe",
            "https://lumen.example.com/terms", "https://lumen.example.com",
        ])
    }

    @Test func probingOpensEachOnceAndNamesWhatIsntAWebAddress() async {
        let probe = CannedURLProbe(["https://lumen.example.com/help": .httpError(404)])
        let statuses = await ReviewRiskFactsLoader.probe(["https://lumen.example.com/help", "lumen.example.com/privacy", "not a link"], with: probe)
        #expect(statuses["https://lumen.example.com/help"] == .httpError(404))
        #expect(statuses["lumen.example.com/privacy"] == .opens)
        if case .unreachable = statuses["not a link"] {} else { Issue.record("expected unreachable") }
        #expect(Set(probe.openedURLs) == ["https://lumen.example.com/help", "https://lumen.example.com/privacy"])
    }

    @Test func aWebAddressWithoutSchemeOpensAsHTTPS() {
        #expect(ReviewRiskFactsLoader.webURL("lumen.example.com/help")?.absoluteString == "https://lumen.example.com/help")
        #expect(ReviewRiskFactsLoader.webURL("http://lumen.example.com")?.scheme == "http")
        #expect(ReviewRiskFactsLoader.webURL("localhost") == nil)
    }

    /// English (U.S.) and German as pushed, every link opened.
    private func pushed(_ statuses: [String: ReviewRiskURLStatus]) throws -> ReviewRiskLinkFacts {
        var facts = try #require(ReviewRiskFactsLoader.linkFacts(storePage: StorePageContentFixtures.editable, privacyURLs: nil))
        facts.statuses = statuses
        return facts
    }

    @Test func aLinkWaitingInReviewAndPushReplacesThePushedOne() throws {
        let broken = "https://lumen.example/support"
        let pushed = try pushed([broken: .httpError(404)])
        var facts = ReviewRiskFacts(appID: "app1", appName: "Lumen Journal")
        facts.links = pushed
        let id = "links:broken.\(broken)"
        func risks() -> [String] {
            guard case let .risks(risks) = LinksCheck().run(facts) else { return [] }
            return risks.map(\.id)
        }
        #expect(risks().contains(id))

        var listing = StorePageContentFixtures.editable.listing()
        listing.edit(.supportURL, in: .englishUS, to: " https://lumen.example/help ")
        let laid = ReviewRiskFactsLoader.laying(listing, over: pushed)
        #expect(laid.supportURLs["en-US"] == "https://lumen.example/help")
        #expect(laid.marketingURLs == pushed.marketingURLs)
        #expect(laid.statuses == pushed.statuses, "a link that waits isn't opened")
        facts.links = laid
        #expect(!risks().contains(id))
    }

    @Test func aLinkWrittenOrClearedInReviewAndPushCounts() throws {
        var listing = StorePageContentFixtures.editable.listing()
        listing.edit(.supportURL, in: .german, to: "https://lumen.example/hilfe")
        listing.edit(.privacyPolicyURL, in: .englishUS, to: "")
        listing.edit(.description, in: .german, to: "Nutzungsbedingungen: https://lumen.example/agb")
        let laid = try ReviewRiskFactsLoader.laying(listing, over: pushed([:]))
        #expect(laid.supportURLs["de-DE"] == "https://lumen.example/hilfe")
        #expect(laid.privacyPolicyURLs["en-US"] == nil)
        #expect(laid.termsURLs["de-DE"] == ["https://lumen.example/agb"])
    }

    @Test func withoutTheStorePageThereAreNoLinkFacts() {
        #expect(ReviewRiskFactsLoader.linkFacts(storePage: nil, privacyURLs: nil) == nil)
    }
}
