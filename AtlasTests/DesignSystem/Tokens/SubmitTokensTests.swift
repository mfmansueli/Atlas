//
//  SubmitTokensTests.swift
//  AtlasTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Atlas

@Suite("Submit tokens")
struct SubmitTokensTests {
    private static let metrics: [String: CGFloat] = [
        "sheetWidth": Metrics.submitSheetWidth,
        "choiceWidth": Metrics.submitChoiceWidth,
        "takeOutWidth": Metrics.submitTakeOutWidth,
        "rowHeight": Metrics.submitRowHeight,
        "checkboxSize": Metrics.submitCheckboxSize,
        "leadSize": Metrics.submitLeadSize,
        "leadSymbol": Metrics.submitLeadSymbol,
        "windowMargin": Metrics.submitSheetWindowMargin,
        "textHeight": Metrics.submitTextHeight,
    ]

    @Test func everySizeMatchesTheJSON() throws {
        let url = try #require(Bundle.main.url(forResource: "design-tokens", withExtension: "json"), "design-tokens.json is in the app")
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let group = try #require((object as? [String: Any])?["submit"] as? [String: Any], "design-tokens.json has a submit group")
        #expect(Set(group.keys.filter { !$0.hasPrefix("$") }) == Set(Self.metrics.keys))
        for (name, value) in Self.metrics {
            #expect((group[name] as? NSNumber)?.doubleValue == Double(value), "\(name)")
        }
    }

    /// Two sheets of 620 and the list's own margin fit the smallest window.
    @Test func theSheetFitsTheSmallestWindow() {
        #expect(Metrics.submitSheetWidth < 860)
        #expect(Metrics.minimumWindowHeight - Metrics.submitSheetWindowMargin > 6 * Metrics.submitRowHeight)
    }
}
