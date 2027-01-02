//
//  AppleWaitTokensTests.swift
//  AtlasTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Atlas

/// Rule zero: a wait's sizes in `Metrics` are the ones
/// `design-tokens.json → appleWait` holds.
@Suite("Apple's wait tokens")
struct AppleWaitTokensTests {
    private static let metrics: [String: CGFloat] = [
        "symbol": Metrics.appleWaitSymbol,
        "sheetWidth": Metrics.appleWaitSheetWidth,
        "leadSize": Metrics.appleWaitLeadSize,
        "leadSymbol": Metrics.appleWaitLeadSymbol,
    ]

    @Test func everySizeMatchesTheJSON() throws {
        let url = try #require(Bundle.main.url(forResource: "design-tokens", withExtension: "json"), "design-tokens.json is in the app")
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let group = try #require((object as? [String: Any])?["appleWait"] as? [String: Any], "design-tokens.json has an appleWait group")
        #expect(Set(group.keys.filter { !$0.hasPrefix("$") }) == Set(Self.metrics.keys))
        for (name, value) in Self.metrics {
            #expect((group[name] as? NSNumber)?.doubleValue == Double(value), "\(name)")
        }
    }
}
