//
//  ReviewRiskGroupingTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The same risk in many languages is one row (Alba: 14 copies of “What’s
/// New names version 1.2.1”), with each language's evidence.
@Suite("App Review risks · repeated risks grouped")
struct ReviewRiskGroupingTests {
    private typealias Fixture = ReviewRiskTextFixtures

    private func whatsNewRisks(_ whatsNew: [String: String]) -> [ReviewRisk] {
        let version = ReviewRiskVersionFacts(
            versionID: "v1", versionString: "1.2.2", state: "PREPARE_FOR_SUBMISSION", isFirstVersion: false, isEditable: true,
            primaryLocale: "en-US", whatsNew: whatsNew
        )
        return Fixture.risks(WhatsNewCheck().run(Fixture.facts(version: version)))
    }

    @Test func oneVersionNamedInEveryLanguageIsOneRisk() throws {
        let locales = ["en-US", "de-DE", "fr-FR", "it", "ja"]
        let found = whatsNewRisks(Dictionary(uniqueKeysWithValues: locales.map { ($0, "Alba 1.2.1 adds widgets.") }))
        #expect(found.count == locales.count)
        let grouped = ReviewRiskGrouping.grouped(found)
        let risk = try #require(grouped.first)
        #expect(grouped.count == 1)
        #expect(risk.id == "whatsNew:whatsNew.otherVersion")
        #expect(risk.title == "What’s New names version 1.2.1 · 5 languages")
        #expect(risk.evidence.count == 5)
        #expect(Set(risk.evidence.compactMap(\.locale)) == Set(locales))
        #expect(risk.level == .likely)
        #expect(risk.fix.arguments["locale"] == nil)
        #expect(risk.fix.arguments["locales"]?.split(separator: ",").count == 5)
    }

    @Test func differentRisksStayApart() {
        let found = whatsNewRisks(["en-US": "Alba 1.2.1 adds widgets.", "de-DE": "Alba 1.2.0 bringt Widgets.", "fr-FR": " "])
        let grouped = ReviewRiskGrouping.grouped(found)
        // Two versions named and one empty language: nothing says the same thing.
        #expect(grouped.count == 3)
        #expect(Set(grouped.map(\.id)) == Set(found.map(\.id)))
    }

    @Test func aRiskInOneLanguageKeepsItsOwnID() throws {
        let found = whatsNewRisks(["en-US": "Alba 1.2.1 adds widgets."])
        let risk = try #require(ReviewRiskGrouping.grouped(found).first)
        #expect(risk.id == "whatsNew:whatsNew.en-US.otherVersion")
        #expect(risk.title.hasSuffix(ReviewRiskTextExcerpt.localeName("en-US")))
    }

    @Test func aRiskAboutTheWholeAppNeverGroups() {
        let risks = [ReviewRiskTestData.risk(.links), ReviewRiskTestData.risk(.accountDeletion)]
        #expect(ReviewRiskGrouping.grouped(risks) == risks)
    }

    @Test func theOrderStaysTheMembersOrder() {
        let app = ReviewRiskTestData.risk(.subscriptionTerms, level: .blocksReview)
        let found = whatsNewRisks(["en-US": "Alba 1.2.1 adds widgets.", "de-DE": "Alba 1.2.1 bringt Widgets."])
        let grouped = ReviewRiskGrouping.grouped([app] + found)
        #expect(grouped.map(\.check) == [.subscriptionTerms, .whatsNew])
    }
}
