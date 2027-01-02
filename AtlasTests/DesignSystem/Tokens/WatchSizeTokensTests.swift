//
//  WatchSizeTokensTests.swift
//  AtlasTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Atlas

/// Rule zero: the Apple Watch size's measures in `Metrics` are the ones
/// `design-tokens.json → watchSize` holds.
@Suite("Apple Watch size tokens")
struct WatchSizeTokensTests {
    private static let metrics: [String: Double] = [
        "sheetWidth": Metrics.watchSizeSheetWidth,
        "sheetMinHeight": Metrics.watchSizeSheetMinHeight,
        "sheetHeight": Metrics.watchSizeSheetHeight,
        "swapThumbWidth": Metrics.watchSwapThumbWidth,
        "comesOffOpacity": Metrics.watchComesOffOpacity,
    ]

    @Test func everyMeasureMatchesTheJSON() throws {
        let url = try #require(Bundle.main.url(forResource: "design-tokens", withExtension: "json"), "design-tokens.json is in the app")
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let group = try #require((object as? [String: Any])?["watchSize"] as? [String: Any], "design-tokens.json has a watchSize group")
        #expect(Set(group.keys.filter { !$0.hasPrefix("$") }) == Set(Self.metrics.keys))
        for (name, value) in Self.metrics {
            #expect((group[name] as? NSNumber)?.doubleValue == value, "\(name)")
        }
    }

    /// The sheet fits over the smallest window.
    @Test func theSheetFitsTheSmallestWindow() {
        #expect(Metrics.watchSizeSheetWidth < Metrics.minimumWindowWidth)
        #expect(Metrics.watchSizeSheetHeight < Metrics.minimumWindowHeight)
    }
}
