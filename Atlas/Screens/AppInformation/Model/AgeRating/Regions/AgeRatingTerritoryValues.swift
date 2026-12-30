//
//  AgeRatingTerritoryValues.swift
//  Atlas
//

import Foundation

/// Apple's own age rating in each country, from
/// `GET /v1/appInfos/{id}/territoryAgeRatings`: what the saved answers, an
/// override and official ratings add up to there. The page shows it beside
/// what Atlas works out from the answers.
struct AgeRatingTerritoryValues: Hashable, Sendable {
    /// The API's value (`THIRTEEN_PLUS`) by territory ID.
    var values: [String: String]

    func value(in territoryID: String) -> String? { values[territoryID] }

    /// Apple's value for one of the countries with ratings of their own, as
    /// people read it.
    func title(in region: AgeRatingRegion) -> String? {
        value(in: region.territoryID).map { Self.title($0) }
    }

    /// The rating in most of the other countries.
    var everywhereElse: String? {
        let counts = Dictionary(grouping: others.values, by: \.self).mapValues(\.count)
        return counts.max { ($0.value, $1.key) < ($1.value, $0.key) }?.key
    }

    /// Other countries where Apple shows something else, e.g. France's 18+,
    /// by name.
    var exceptions: [(territoryID: String, title: String)] {
        let usual = everywhereElse
        return others.filter { $0.value != usual }
            .map { (territoryID: $0.key, title: Self.title($0.value)) }
            .sorted { Self.name($0.territoryID).localizedStandardCompare(Self.name($1.territoryID)) == .orderedAscending }
    }

    static func name(_ territoryID: String) -> String {
        TerritoryCatalog.standard.territory(alpha3: territoryID)?.name ?? territoryID
    }

    private var others: [String: String] {
        let regions = Set(AgeRatingRegion.allCases.map(\.territoryID))
        return values.filter { !regions.contains($0.key) }
    }

    /// Every `AppStoreAgeRating` value: Brazil's L, Korea's ALL, Vietnam's
    /// 00+ and 1+ to 21+.
    static func title(_ apiValue: String) -> String {
        switch apiValue {
        case "L": return "L"
        case "ALL": return String(localized: "All")
        case "ZERO_ZERO": return "00+"
        case "UNRATED": return AgeRating.unrated.title
        default:
            guard let age = ages.firstIndex(of: apiValue) else { return apiValue }
            return "\(age + 1)+"
        }
    }

    /// 1+ to 21+, by position.
    private static let ages = [
        "ONE", "TWO", "THREE", "FOUR", "FIVE", "SIX", "SEVEN", "EIGHT", "NINE", "TEN", "ELEVEN", "TWELVE", "THIRTEEN", "FOURTEEN",
        "FIFTEEN", "SIXTEEN", "SEVENTEEN", "EIGHTEEN", "NINETEEN", "TWENTY", "TWENTY_ONE",
    ].map { $0 + "_PLUS" }
}
