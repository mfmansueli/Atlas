//
//  CampaignLinksTokensTests.swift
//  AtlasTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Atlas

/// Rule zero: board 109's sizes in `Metrics` are the ones
/// `design-tokens.json → campaignLinks` holds.
@Suite("Campaign links tokens")
struct CampaignLinksTokensTests {
    private static let metrics: [String: CGFloat] = [
        "stepNumber": Metrics.linkStepNumber,
        "downloadsColumn": Metrics.linkDownloadsColumn,
        "copyColumn": Metrics.linkCopyColumn,
        "nameShare": Metrics.linkNameShare,
        "opensShare": Metrics.linkOpensShare,
        "newLinkSheetWidth": Metrics.newLinkSheetWidth,
        "providerNumberField": Metrics.providerNumberField,
    ]

    @Test func everySizeMatchesTheJSON() throws {
        let url = try #require(Bundle.main.url(forResource: "design-tokens", withExtension: "json"), "design-tokens.json is in the app")
        let tokens = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let links = try #require(tokens["campaignLinks"] as? [String: Any], "design-tokens.json has a campaignLinks group")
        #expect(Set(links.keys.filter { !$0.hasPrefix("$") }) == Set(Self.metrics.keys))
        for (name, value) in Self.metrics {
            let number = try #require(links[name] as? NSNumber, "\(name) is a number")
            #expect(CGFloat(number.doubleValue) == value, "\(name)")
        }
    }
}
