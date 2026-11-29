//
//  TerritoryRatings.swift
//  Atlas
//

import Foundation

/// How many App Store ratings the app has in each storefront read, and
/// their average: "Both ratings (5 ★) come from Italy" (board 96).
struct TerritoryRatings: Hashable, Sendable {
    /// By ISO alpha-2, uppercase.
    var counts: [String: Int] = [:]
    var averages: [String: Double] = [:]

    var total: Int { counts.values.reduce(0, +) }

    func count(in territory: String) -> Int {
        counts[territory.uppercased()] ?? 0
    }

    func average(in territory: String) -> Double? {
        averages[territory.uppercased()]
    }

    /// From the App Store's answers for `countries`.
    static func make(_ ratings: StoreRatings, countries: Set<String>) -> TerritoryRatings {
        var result = TerritoryRatings()
        for country in countries {
            guard case let .rated(average) = ratings.status(inCountry: country), let count = ratings.count(inCountry: country), count > 0 else { continue }
            result.counts[country.uppercased()] = count
            result.averages[country.uppercased()] = average
        }
        return result
    }
}
