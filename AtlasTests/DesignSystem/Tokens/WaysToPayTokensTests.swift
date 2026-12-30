//
//  WaysToPayTokensTests.swift
//  AtlasTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Atlas

/// Rule zero: the sizes of Ways to Pay in `Metrics` are the ones
/// `design-tokens.json → waysToPay` holds.
@Suite("Ways to Pay tokens")
struct WaysToPayTokensTests {
    private static let metrics: [String: Double] = [
        "rowHeight": Metrics.payTableRowHeight,
        "fieldRowHeight": Metrics.payFieldRowHeight,
        "fieldHeight": Metrics.payFieldHeight,
        "priceFieldWidth": Metrics.payPriceFieldWidth,
        "tableFieldWidth": Metrics.payTableFieldWidth,
        "seatsFieldWidth": Metrics.paySeatsFieldWidth,
        "removeColumnWidth": Metrics.payRemoveColumnWidth,
        "rangeTrack": Metrics.payRangeTrack,
        "rangeKnob": Metrics.payRangeKnob,
        "rangeHeight": Metrics.payRangeHeight,
        "countriesSheetWidth": Metrics.payCountriesSheetWidth,
        "countriesListHeight": Metrics.payCountriesListHeight,
        "confirmationSheetWidth": Metrics.payConfirmationSheetWidth,
        "startsPopoverWidth": Metrics.payStartsPopoverWidth,
        "countryListHeight": Metrics.payCountryListHeight,
        "titleMinWidth": Metrics.payTitleMinWidth,
        "summaryMinWidth": Metrics.paySummaryMinWidth,
        "stopNoteWidth": Metrics.payStopNoteWidth,
    ]

    @Test func everySizeMatchesTheJSON() throws {
        let url = try #require(Bundle.main.url(forResource: "design-tokens", withExtension: "json"), "design-tokens.json is in the app")
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let group = try #require((object as? [String: Any])?["waysToPay"] as? [String: Any], "design-tokens.json has a waysToPay group")
        #expect(Set(group.keys.filter { !$0.hasPrefix("$") }) == Set(Self.metrics.keys))
        for (name, value) in Self.metrics {
            #expect((group[name] as? NSNumber)?.doubleValue == value, "\(name)")
        }
    }
}
