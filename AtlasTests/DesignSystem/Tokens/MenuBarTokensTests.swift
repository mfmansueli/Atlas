//
//  MenuBarTokensTests.swift
//  AtlasTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Atlas

/// Rule zero: the menu bar menu's sizes in `Metrics` are the ones
/// `design-tokens.json → menuBar` holds.
@Suite("Menu bar tokens")
struct MenuBarTokensTests {
    private static let metrics: [String: Double] = [
        "width": Metrics.menuBarWidth,
        "rowInset": Metrics.menuBarRowInset,
        "rowSpacing": Metrics.menuBarRowSpacing,
        "rowMinHeight": Metrics.menuBarRowMinHeight,
        "listFade": Metrics.menuBarListFade,
    ]

    @Test func everySizeMatchesTheJSON() throws {
        let url = try #require(Bundle.main.url(forResource: "design-tokens", withExtension: "json"), "design-tokens.json is in the app")
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let menuBar = try #require((object as? [String: Any])?["menuBar"] as? [String: Any], "design-tokens.json has a menuBar group")
        #expect(Set(menuBar.keys.filter { !$0.hasPrefix("$") }) == Set(Self.metrics.keys))
        for (name, value) in Self.metrics {
            #expect((menuBar[name] as? NSNumber)?.doubleValue == value, "\(name)")
        }
    }
}
