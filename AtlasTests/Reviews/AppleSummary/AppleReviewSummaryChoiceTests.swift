//
//  AppleReviewSummaryChoiceTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Which of Apple's summaries shows: the chosen country's, or the one of
/// the country with the most reviews.
@Suite("Reviews · which of Apple's summaries")
struct AppleReviewSummaryChoiceTests {
    private typealias Fix = AppleReviewSummaryFixtures

    private func choice(
        _ summaries: [AppleReviewSummary], country: String? = nil, territories: [String] = ["US", "DE", "AT", "JP"]
    ) -> AppleReviewSummaryChoice {
        AppleReviewSummaryChoice(summaries, country: country, territories: territories, language: "en")
    }

    @Test func allCountriesShowsTheOneWithTheMostReviews() {
        let choice = choice(Fix.all)
        #expect(choice.shown.map(\.territory) == ["US"])
        // Italy has one, but no review here to choose it by.
        #expect(choice.otherCountries == 2)
        #expect(choice.othersText == "2 more countries have one. Choose a country above the list.")
        #expect(!choice.namesPlatform)
    }

    @Test func aCountryWithoutOneIsPassedOver() {
        #expect(choice(Fix.all, territories: ["AT", "DE", "US"]).shown.map(\.territory) == ["DE"])
        #expect(choice([Fix.summary("IT")], territories: ["US"]).shown.map(\.territory) == ["IT"])
    }

    @Test func aChosenCountryShowsItsOwnOrNothing() {
        let germany = choice(Fix.all, country: "DE")
        #expect(germany.shown.map(\.territory) == ["DE"])
        #expect(germany.othersText == nil)
        #expect(choice(Fix.all, country: "AT").shown.isEmpty)
    }

    @Test func appleHasNone() {
        #expect(choice([]).shown.isEmpty)
        #expect(choice([]).othersText == nil)
    }

    @Test func oneOtherCountryIsSaidInTheSingular() {
        #expect(choice([Fix.summary("US"), Fix.summary("DE")]).othersText == "1 more country has one. Choose a country above the list.")
    }

    @Test func eachPlatformHasItsOwn() {
        let choice = choice([Fix.summary("US", platform: "MAC_OS", id: "mac"), Fix.summary("US", id: "ios")])
        #expect(choice.shown.map(\.id) == ["ios", "mac"])
        #expect(choice.namesPlatform)
        #expect(choice.otherCountries == 0)
    }

    @Test func theAppsLanguageComesBeforeTheNewest() {
        let english = Fix.summary("DE", language: "en-US", daysAgo: 9, id: "en")
        let german = Fix.summary("DE", language: "de", daysAgo: 1, id: "de")
        let older = Fix.summary("DE", language: "de", daysAgo: 5, id: "old")
        #expect(choice([german, english]).shown.map(\.id) == ["en"])
        #expect(choice([older, german]).shown.map(\.id) == ["de"])
    }
}
