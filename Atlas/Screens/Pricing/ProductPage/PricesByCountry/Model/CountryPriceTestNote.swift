//
//  CountryPriceTestNote.swift
//  Atlas
//

import Foundation

/// A country in a running price test, or in the region it's compared
/// with (board 76): How it's set reads "Price test · until Dec 23" and the
/// Change column the price before the test; a new price in the popover
/// warns first.
struct CountryPriceTestNote: Hashable, Sendable {
    enum Role: Hashable, Sendable {
        /// Its price is the test's, or will be on its first day.
        case test
        /// Its price stays as it is: the test's comparison.
        case comparison
    }

    var role: Role
    var testID: PriceTest.ID
    /// "Europe", the test's region.
    var regionTitle: String
    /// The comparison region's name, "Asia Pacific".
    var comparisonTitle: String?
    /// Day 28.
    var endsOn: Date
    /// How many countries the test moves.
    var countryCount: Int
    /// The price before the test (a test country only).
    var oldPrice: Decimal?
    /// The day Apple starts the test price, until it has.
    var startsOn: Date?
    /// The day the old prices are back; nil until they're pushed.
    var returnsOn: Date?

    /// "Price test · until Dec 23", or from when before it starts.
    var sourceText: String {
        if let startsOn { return String(localized: "Price test · from \(PriceTestText.shortDate(startsOn))", comment: "kind:label") }
        guard let returnsOn else { return String(localized: "Price test · no end pushed", comment: "kind:label") }
        return String(localized: "Price test · until \(PriceTestText.shortDate(returnsOn))", comment: "kind:label")
    }

    /// The popover's warning before a new price.
    func popoverWarning(countryName: String) -> String {
        switch role {
        case .test:
            String(
                localized: """
                \(countryName) is in the \(regionTitle) price test. A new price here ends the test in all \(countryCount) countries.
                """,
                comment: "kind:inline-warning"
            )
        case .comparison:
            String(
                localized: """
                \(countryName) is in \(comparisonTitle ?? ""), the comparison for the \(regionTitle) test. \
                A new price here makes the result less sure.
                """,
                comment: "kind:inline-warning"
            )
        }
    }
}
