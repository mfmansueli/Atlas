//
//  DevicePageRating.swift
//  Atlas
//

import Foundation

/// The rating line of the page Preview draws, in the storefront's own
/// words: "4.7 ★ · 1,204 ratings".
struct DevicePageRating: Hashable, Sendable {
    let status: StoreRatings.Status
    let count: Int?
    let localeCode: String

    init(ratings: StoreRatings, locale: StoreLocale) {
        status = ratings.status(for: locale)
        count = ratings.count(inCountry: locale.regionCode)
        localeCode = locale.code
    }

    /// Nil until the App Store answers.
    var line: String? {
        let words = AppStoreWords.words(for: localeCode)
        switch status {
        case .unknown: return nil
        case .unrated: return words.noRatings
        case let .rated(average):
            let stars = "\(Self.text(average)) ★"
            guard let count else { return stars }
            let counted = words.ratings.replacingOccurrences(of: "%@", with: count.formatted())
            // Inside a line, English writes it small.
            return "\(stars) · \(localeCode.hasPrefix("en") ? counted.lowercased() : counted)"
        }
    }

    /// "4.7 stars, 1,204 ratings".
    var accessibilityText: String? {
        switch status {
        case .unknown: return nil
        case .unrated: return AppStoreWords.words(for: localeCode).noRatings
        case let .rated(average):
            guard let count else { return String(localized: "\(Self.text(average)) stars", comment: "kind:accessibility-label") }
            return String(
                localized: "\(Self.text(average)) stars, \(count.formatted()) ratings",
                comment: "kind:accessibility-label · the average and how many ratings"
            )
        }
    }

    private static func text(_ average: Double) -> String {
        average.formatted(.number.precision(.fractionLength(1)))
    }
}
