//
//  PageTestTokensTests.swift
//  AtlasTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Atlas

/// Rule zero: the page test's sizes in `Metrics` are the ones
/// `design-tokens.json → pageTest` holds.
@Suite("Page test tokens")
struct PageTestTokensTests {
    private let pageTest: [String: Any]

    init() throws {
        let url = try #require(Bundle.main.url(forResource: "design-tokens", withExtension: "json"), "design-tokens.json is in the app")
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let tokens = try #require(object as? [String: Any])
        pageTest = try #require(tokens["pageTest"] as? [String: Any], "design-tokens.json has a pageTest group")
    }

    private static let metrics: [String: CGFloat] = [
        "cardMinWidth": Metrics.pageTestCardMinWidth,
        "cardGap": Metrics.pageTestCardGap,
        "cardRadius": Metrics.pageTestCardRadius,
        "cardPadding": Metrics.pageTestCardPadding,
        "cardSpacing": Metrics.pageTestCardSpacing,
        "problemEdge": Metrics.pageTestProblemEdge,
        "iconSide": Metrics.pageTestIconSide,
        "shotHeight": Metrics.pageTestShotHeight,
        "shotCompactHeight": Metrics.pageTestShotCompactHeight,
        "compactWidth": Metrics.pageTestCompactWidth,
        "textMinWidth": Metrics.pageTestTextMinWidth,
        "useSheetWidth": Metrics.pageTestUseSheetWidth,
        "sheetListHeight": Metrics.pageTestSheetListHeight,
        "sheetWidth": Metrics.pageTestSheetWidth,
        "confirmSheetWidth": Metrics.pageTestConfirmSheetWidth,
        "stripHeight": Metrics.pageTestStripHeight,
        "symbolColumn": Metrics.pageTestSymbolColumn,
    ]

    @Test func everySizeMatchesTheJSON() throws {
        let names = Set(pageTest.keys.filter { !$0.hasPrefix("$") })
        #expect(names == Set(Self.metrics.keys), "the JSON names every page test metric, and only those")
        for (name, value) in Self.metrics {
            let number = try #require(pageTest[name] as? NSNumber, "\(name)")
            #expect(abs(CGFloat(number.doubleValue) - value) < 0.001, "\(name): \(value) in Metrics, \(number) in the JSON")
        }
    }
}
