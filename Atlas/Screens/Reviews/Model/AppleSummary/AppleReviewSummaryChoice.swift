//
//  AppleReviewSummaryChoice.swift
//  Atlas
//

import Foundation

/// Which of Apple's summaries the sidebar shows: the chosen country's, or
/// with All Countries the one of the country with the most reviews.
struct AppleReviewSummaryChoice: Hashable, Sendable {
    /// One per platform, iOS first; empty when Apple has none there.
    var shown: [AppleReviewSummary] = []
    /// How many other countries that can be chosen have one; 0 once one is.
    var otherCountries = 0
    /// Apple has one for more than one platform: each says which.
    var namesPlatform = false

    private static let platforms = ["IOS", "MAC_OS", "VISION_OS", "TV_OS"]

    /// `territories`: the countries with reviews on this Mac, the most
    /// reviews first.
    init(_ summaries: [AppleReviewSummary], country: String?, territories: [String], language: String = ReviewLanguage.appLanguageCode) {
        let byCountry = Dictionary(grouping: summaries, by: \.territory)
        let first = territories.first { byCountry[$0] != nil } ?? summaries.max { $0.date < $1.date }?.territory
        guard let place = country ?? first, let there = byCountry[place] else { return }
        shown = Dictionary(grouping: there, by: \.platform).compactMap { _, same in Self.best(of: same, language: language) }
            .sorted { Self.rank($0.platform) < Self.rank($1.platform) }
        otherCountries = country == nil ? territories.count { $0 != place && byCountry[$0] != nil } : 0
        namesPlatform = Set(summaries.map(\.platform)).count > 1
    }

    /// "4 more countries have one. Choose a country above the list."
    var othersText: String? {
        switch otherCountries {
        case 0: nil
        case 1:
            String(
                localized: "1 more country has one. Choose a country above the list.", comment: "kind:footnote · Reviews, Apple’s summary of another country"
            )
        default:
            String(
                localized: "\(otherCountries) more countries have one. Choose a country above the list.",
                comment: "kind:footnote · Reviews, Apple’s summaries of other countries"
            )
        }
    }

    /// Apple may have several for one country, in different languages: the
    /// app's own first, else the newest.
    private static func best(of summaries: [AppleReviewSummary], language: String) -> AppleReviewSummary? {
        let own = summaries.filter { ReviewTheme.base($0.languageCode) == language }
        return (own.isEmpty ? summaries : own).max { $0.date < $1.date }
    }

    private static func rank(_ platform: String) -> Int {
        platforms.firstIndex(of: platform) ?? platforms.count
    }
}
