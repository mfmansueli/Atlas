//
//  TwoPathTokensTests.swift
//  AtlasTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Atlas

/// Rule zero: the two paths' sizes (board 95) in `Metrics` are the ones
/// `design-tokens.json → analyticsOverview.twoPath` holds.
@Suite("Two paths tokens")
struct TwoPathTokensTests {
    private static let metrics: [String: CGFloat] = [
        "rule": Metrics.twoPathRule,
        "splitBar": Metrics.twoPathSplitBar,
        "boxMinWidth": Metrics.twoPathBoxMinWidth,
        "sourceTableCompactWidth": Metrics.sourceTableCompactWidth,
        "chartHeight": Metrics.twoPathChartHeight,
    ]

    @Test func everySizeMatchesTheJSON() throws {
        let url = try #require(Bundle.main.url(forResource: "design-tokens", withExtension: "json"), "design-tokens.json is in the app")
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let tokens = try #require(object as? [String: Any])
        let overview = try #require(tokens["analyticsOverview"] as? [String: Any])
        let twoPath = try #require(overview["twoPath"] as? [String: Any], "design-tokens.json has analyticsOverview.twoPath")
        #expect(Set(twoPath.keys.filter { !$0.hasPrefix("$") }) == Set(Self.metrics.keys))
        for (name, value) in Self.metrics {
            let number = try #require(twoPath[name] as? NSNumber, "\(name) is a number")
            #expect(CGFloat(number.doubleValue) == value, "\(name)")
        }
    }
}
