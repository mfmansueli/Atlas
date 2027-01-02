//
//  WordsTokensTests.swift
//  AtlasTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Atlas

/// Rule zero: Check Words' sizes in `Metrics` are the ones
/// `design-tokens.json → words` holds.
@Suite("Words tokens")
struct WordsTokensTests {
    private static let metrics: [String: Double] = [
        "chipHeight": Metrics.wordChipHeight,
        "chipPadding": Metrics.wordChipPadding,
        "chipSpacing": Metrics.wordChipSpacing,
        "popularityBarWidth": Metrics.popularityBarWidth,
        "popularityBarHeight": Metrics.popularityBarHeight,
        "popularityBarGap": Metrics.popularityBarGap,
        "popularityColumnMinWidth": Metrics.popularityColumnMinWidth,
        "wordColumnShare": Metrics.wordColumnShare,
        "rowPadding": Metrics.wordRowPadding,
        "headerPadding": Metrics.wordHeaderPadding,
        "appsWidth": Metrics.wordAppsWidth,
        "tableMinWidth": Metrics.wordTableMinWidth,
        "columnsSpacing": Metrics.wordColumnsSpacing,
        "cardSpacing": Metrics.wordCardSpacing,
        "noteSpacing": Metrics.wordNoteSpacing,
        "tryWordWidth": Metrics.tryWordWidth,
        "connectWidth": Metrics.connectAppleAdsWidth,
        "countryWidth": Metrics.wordCountryWidth,
        "countryListHeight": Metrics.wordCountryListHeight,
        "makeRoomWidth": Metrics.makeRoomWidth,
        "categoryRowPadding": Metrics.categoryRowPadding,
        "nearLimitCount": Double(Metrics.wordNearLimitCount),
    ]

    @Test func everySizeMatchesTheJSON() throws {
        let url = try #require(Bundle.main.url(forResource: "design-tokens", withExtension: "json"), "design-tokens.json is in the app")
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let group = try #require((object as? [String: Any])?["words"] as? [String: Any], "design-tokens.json has a words group")
        #expect(Set(group.keys.filter { !$0.hasPrefix("$") }) == Set(Self.metrics.keys))
        for (name, value) in Self.metrics {
            #expect((group[name] as? NSNumber)?.doubleValue == value, "\(name)")
        }
    }
}
