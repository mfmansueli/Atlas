//
//  ReviewSheetTokensTests.swift
//  AtlasTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Atlas

/// Rule zero: Review & Push's sizes in `Metrics` are the ones
/// `design-tokens.json → reviewSheet` holds.
@Suite("Review & Push sheet tokens")
struct ReviewSheetTokensTests {
    private static let metrics: [String: Double] = [
        "width": Metrics.reviewSheetWidth,
        "height": Metrics.reviewSheetHeight,
        "imagesWidth": Metrics.reviewSheetImagesWidth,
        "imagesHeight": Metrics.reviewSheetImagesHeight,
        "windowMargin": Metrics.reviewSheetWindowMargin,
        "textMinWidth": Metrics.reviewSheetTextMinWidth,
        "restoreWidth": Metrics.reviewRestoreSheetWidth,
        "restoreHeight": Metrics.reviewRestoreSheetHeight,
        "restoreStripWidth": Metrics.reviewRestoreStripWidth,
        "restoreLanguagesWidth": Metrics.reviewRestoreLanguagesWidth,
        "restoreThumbWidth": Metrics.reviewRestoreThumbWidth,
        "restoreTabletThumbWidth": Metrics.reviewRestoreTabletThumbWidth,
    ]

    @Test func everySizeMatchesTheJSON() throws {
        let url = try #require(Bundle.main.url(forResource: "design-tokens", withExtension: "json"), "design-tokens.json is in the app")
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let group = try #require((object as? [String: Any])?["reviewSheet"] as? [String: Any], "design-tokens.json has a reviewSheet group")
        #expect(Set(group.keys.filter { !$0.hasPrefix("$") }) == Set(Self.metrics.keys))
        for (name, value) in Self.metrics {
            #expect((group[name] as? NSNumber)?.doubleValue == value, "\(name)")
        }
    }
}
