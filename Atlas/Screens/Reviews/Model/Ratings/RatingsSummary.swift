//
//  RatingsSummary.swift
//  Atlas
//

import Foundation

/// The Ratings card: Apple's average and count across the storefronts
/// read, how many of those ratings came without a written review, the
/// written reviews' stars, and the current version against before.
struct RatingsSummary: Hashable, Sendable {
    /// Apple's averages weighted by each storefront's number of ratings;
    /// nil before any storefront answered with a rating.
    var average: Double?
    var ratingCount = 0
    /// Storefronts that have a rating, of the ones read.
    var storefrontCount = 0
    /// Storefronts that haven't answered yet (ISO alpha-2, sorted): the
    /// average and the count leave them out.
    var missingCountries: [String] = []
    /// Apple's count of the app's written reviews; nil when unknown.
    var writtenCount: Int?
    /// The written reviews of the last `days`.
    var histogram = StarHistogram()
    var days = RatingsSummary.days
    var comparison: VersionRatingComparison?
    /// Each storefront's count and average, for Analytics' "Is this you?"
    /// (board 96).
    var territories = TerritoryRatings()

    /// How far back the bars count written reviews.
    static let days = 90

    /// How many times the storefronts that didn't answer are asked again
    /// while a page showing the ratings is open, a minute apart.
    static let followUps = 5

    /// How many storefronts with reviews are asked for their rating,
    /// besides `largeStorefronts`.
    static let countryLimit = 40

    /// The App Store's largest storefronts, always asked: ratings come
    /// without a written review too, so an app with no reviews in a
    /// country (Alba: 2 ratings in Italy, no reviews) can still be rated
    /// there.
    static let largeStorefronts: Set<String> = [
        "US", "CN", "JP", "GB", "DE", "FR", "KR", "CA", "AU", "BR", "IT", "ES", "MX", "IN", "RU", "NL", "TR", "SA", "AE", "CH",
        "SE", "TW", "HK", "ID", "TH", "PH", "VN", "PL", "BE", "AT", "PT", "NO", "DK", "IL", "SG", "MY", "ZA", "NZ", "AR", "CL",
    ]

    /// The storefronts asked for their rating: the ones with the most
    /// reviews, and the largest ones. Each answer is kept a day
    /// (`StoreRatingLookup`).
    static func countries(for reviews: [AppReview]) -> Set<String> {
        let reviewed = Dictionary(grouping: reviews.filter { !$0.territory.isEmpty }, by: \.territory)
            .sorted { $0.value.count == $1.value.count ? $0.key < $1.key : $0.value.count > $1.value.count }
            .prefix(countryLimit)
            .map(\.key)
        return largeStorefronts.union(reviewed)
    }

    static func make(
        ratings: StoreRatings,
        countries: Set<String>,
        reviews: [AppReview],
        writtenCount: Int? = nil,
        version: String?,
        now: Date
    ) -> RatingsSummary {
        var summary = RatingsSummary()
        summary.writtenCount = writtenCount
        var weighted = 0.0
        for country in countries {
            guard case let .rated(average) = ratings.status(inCountry: country), let count = ratings.count(inCountry: country), count > 0 else { continue }
            weighted += average * Double(count)
            summary.ratingCount += count
            summary.storefrontCount += 1
        }
        summary.missingCountries = countries.filter { ratings.status(inCountry: $0) == .unknown }.sorted()
        summary.average = summary.ratingCount > 0 ? weighted / Double(summary.ratingCount) : nil
        summary.territories = TerritoryRatings.make(ratings, countries: countries)
        let start = now.addingTimeInterval(-Double(days) * 24 * 60 * 60)
        summary.histogram = StarHistogram(reviews.filter { $0.date >= start })
        summary.comparison = VersionRatingComparison.make(reviews: reviews, version: version)
        return summary
    }

    /// Ratings that came with stars only, no written review: Apple's count
    /// minus the written reviews. Nil when either is unknown, or when the
    /// written reviews outnumber the ratings (a reset rating summary).
    var starsOnlyCount: Int? {
        guard let writtenCount, ratingCount > 0, ratingCount >= writtenCount else { return nil }
        return ratingCount - writtenCount
    }

    /// 0 to 1: the share of the ratings that came with a written review.
    var writtenShare: Double {
        guard let starsOnlyCount, ratingCount > 0 else { return 0 }
        return Double(ratingCount - starsOnlyCount) / Double(ratingCount)
    }

    /// "Stars only: 11,634".
    var starsOnlyText: String? {
        starsOnlyCount.map { String(localized: "Stars only: \(ReviewText.count($0))", comment: "kind:label") }
    }

    /// "Written: 1,206".
    var writtenText: String? {
        guard starsOnlyCount != nil, let writtenCount else { return nil }
        return String(localized: "Written: \(ReviewText.count(writtenCount))", comment: "kind:label")
    }

    /// "11,634 of 12,840 ratings have no written review.", for VoiceOver
    /// and the bar's help.
    var starsOnlySentence: String? {
        guard let starsOnlyCount else { return nil }
        return String(
            localized: "\(ReviewText.count(starsOnlyCount)) of \(ReviewText.count(ratingCount)) ratings have no written review.",
            comment: "kind:accessibility"
        )
    }

    /// "4.6", or "–" before Apple answered.
    var averageText: String {
        average.map(ReviewText.rating) ?? "–"
    }

    /// "12,840 ratings in 23 countries, Apple’s average. Bars: the 1,206
    /// written reviews of the last 90 days."
    var countText: String {
        let bars = histogram.total == 0
            ? String(localized: "No written reviews in the last \(days) days.")
            : String(localized: "Bars: the \(ReviewText.count(histogram.total)) written reviews of the last \(days) days.")
        guard ratingCount > 0 else { return String(localized: "No ratings read from the App Store yet.") + " " + bars }
        let places = storefrontCount == 1 ? String(localized: "1 country") : String(localized: "\(storefrontCount) countries")
        let ratings = ratingCount == 1 ? String(localized: "1 rating") : String(localized: "\(ReviewText.count(ratingCount)) ratings")
        let known = String(localized: "\(ratings) in \(places), Apple’s average.")
        return [known, missingText, bars].compactMap(\.self).joined(separator: " ")
    }

    /// "No answer from Japan yet.", "17 countries haven’t answered yet.";
    /// nil when every storefront did.
    var missingText: String? {
        guard let first = missingCountries.first else { return nil }
        return missingCountries.count == 1
            ? String(localized: "No answer from \(StoreCountryName.phrase(first)) yet.", comment: "kind:label · the App Store didn't give a country's rating")
            : String(localized: "\(missingCountries.count) countries haven’t answered yet.", comment: "kind:label · App Store ratings still to ask for")
    }

    /// "Not in the average yet: Brazil, Japan…", for the line's help.
    var missingNames: String? {
        guard !missingCountries.isEmpty else { return nil }
        let names = missingCountries.map { StoreCountryName.phrase($0) }.sorted().formatted(.list(type: .and))
        return String(localized: "Not in the average yet: \(names).", comment: "kind:tooltip · countries whose rating Atlas hasn't read")
    }
}
