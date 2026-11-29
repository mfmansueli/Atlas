//
//  RatingsSummary+Average.swift
//  Atlas
//

import Foundation

// The average on its own, for the lines that quote it beside something
// else: the toolbar's “4.7 ★ · 4 reviews without a reply” and the
// Overview's Ratings & Reviews row.
extension RatingsSummary {
    /// The App Store's average across the storefronts the Ratings card asks
    /// (each answer is kept a day), or nil before any has a rating.
    @MainActor
    static func average(of app: StoreApp, archive: ReviewsArchive, services: any ReviewsServices, now: Date = .now) async -> Double? {
        await summary(of: app, archive: archive, services: services, now: now).average
    }

    /// The Ratings card's summary, for a line that also quotes how many
    /// ratings the average is from (Analytics' Rating: “5.0 ★ · 2 ratings”).
    @MainActor
    static func summary(of app: StoreApp, archive: ReviewsArchive, services: any ReviewsServices, now: Date = .now) async -> RatingsSummary {
        let countries = countries(for: archive.reviews)
        let ratings = await services.ratings(for: app, countries: countries)
        return make(
            ratings: ratings, countries: countries, reviews: archive.reviews, writtenCount: archive.writtenCount,
            version: archive.currentVersion, now: now
        )
    }

    /// “4.7 ★”.
    static func starsText(_ average: Double) -> String {
        String(localized: "\(ReviewText.rating(average)) ★", comment: "kind:other")
    }
}
