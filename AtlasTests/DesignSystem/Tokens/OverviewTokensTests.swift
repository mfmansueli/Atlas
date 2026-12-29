//
//  OverviewTokensTests.swift
//  Atlas
//

import CoreGraphics
import Foundation
import Testing
@testable import Atlas

@Suite("Overview tokens")
struct OverviewTokensTests {
    private static let metrics: [String: Double] = [
        "pageWidth": Metrics.overviewPageWidth,
        "narrowWidth": Metrics.overviewNarrowWidth,
        "cardPadding": Metrics.overviewCardPadding,
        "stepSize": Metrics.overviewStepSize,
        "stepLine": Metrics.overviewStepLine,
        "stepLineNarrow": Metrics.overviewStepLineNarrow,
        "stepLineThickness": Metrics.overviewStepLineThickness,
        "tilePadding": Metrics.overviewTilePadding,
        "leadSize": Metrics.overviewLeadSize,
        "leadSymbol": Metrics.overviewLeadSymbol,
        "rowInset": Metrics.overviewRowInset,
        "detailWidth": Metrics.overviewDetailWidth,
        "pageBottom": Metrics.overviewPageBottom,
        "questionSheetWidth": Metrics.questionSheetWidth,
        "questionProgressHeight": Metrics.questionProgressHeight,
        "questionChoiceHeight": Metrics.questionChoiceHeight,
        "questionRadioSize": Metrics.questionRadioSize,
        "questionChoiceEdge": Metrics.questionChoiceEdge,
        "rejectionMessageHeight": Metrics.rejectionMessageHeight,
        "skeletonCardHeight": Metrics.overviewSkeletonCardHeight,
        "skeletonTileHeight": Metrics.overviewSkeletonTileHeight,
    ]

    @Test func everySizeMatchesTheJSON() throws {
        let url = try #require(Bundle.main.url(forResource: "design-tokens", withExtension: "json"), "design-tokens.json is in the app")
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let group = try #require((object as? [String: Any])?["overview"] as? [String: Any], "design-tokens.json has an overview group")
        #expect(Set(group.keys.filter { !$0.hasPrefix("$") }) == Set(Self.metrics.keys))
        for (name, value) in Self.metrics {
            #expect((group[name] as? NSNumber)?.doubleValue == value, "\(name)")
        }
    }
}
