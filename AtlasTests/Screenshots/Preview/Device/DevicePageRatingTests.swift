//
//  DevicePageRatingTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// The rating line of the page Preview draws.
@Suite("Preview · the rating line")
struct DevicePageRatingTests {
    private func rating(_ status: StoreRatings.Status, count: Int? = nil, locale: StoreLocale = .englishUS) -> DevicePageRating {
        var ratings = StoreRatings.unchecked
        ratings.record(status, count: count, inCountry: locale.regionCode)
        return DevicePageRating(ratings: ratings, locale: locale)
    }

    @Test func englishWritesTheCountSmall() {
        #expect(rating(.rated(4.7), count: 96).line == "\(4.7.formatted()) ★ · 96 ratings")
        #expect(rating(.rated(4.7), count: 96).accessibilityText == "\(4.7.formatted()) stars, 96 ratings")
    }

    @Test func withoutACountItsTheStarsAlone() {
        #expect(rating(.rated(4.7)).line == "\(4.7.formatted()) ★")
        #expect(rating(.rated(4.7)).accessibilityText == "\(4.7.formatted()) stars")
    }

    @Test func nothingShowsUntilTheAppStoreAnswers() {
        let unknown = DevicePageRating(ratings: .unchecked, locale: .englishUS)
        #expect(unknown.line == nil)
        #expect(unknown.accessibilityText == nil)
    }

    @Test func anAppWithoutRatingsSaysSoInTheStoresLanguage() {
        #expect(rating(.unrated).line == AppStoreWords.words(for: "en-US").noRatings)
        #expect(rating(.unrated, locale: .german).line == AppStoreWords.words(for: "de-DE").noRatings)
    }
}
