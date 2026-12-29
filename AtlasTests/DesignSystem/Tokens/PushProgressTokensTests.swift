//
//  PushProgressTokensTests.swift
//  AtlasTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Atlas

/// Rule zero: the push rows' sizes in `Metrics` are the ones
/// `design-tokens.json → pushProgress` holds.
@Suite("Push progress tokens")
struct PushProgressTokensTests {
    private static let metrics: [String: Double] = [
        "stateWidth": Metrics.pushStateWidth,
        "rowSpacing": Metrics.pushRowSpacing,
        "chevron": Metrics.pushChevron,
        "partMinWidth": Metrics.pushPartMinWidth,
    ]

    @Test func everySizeMatchesTheJSON() throws {
        let url = try #require(Bundle.main.url(forResource: "design-tokens", withExtension: "json"), "design-tokens.json is in the app")
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let group = try #require((object as? [String: Any])?["pushProgress"] as? [String: Any], "design-tokens.json has a pushProgress group")
        #expect(Set(group.keys.filter { !$0.hasPrefix("$") }) == Set(Self.metrics.keys))
        for (name, value) in Self.metrics {
            #expect((group[name] as? NSNumber)?.doubleValue == value, "\(name)")
        }
    }
}
