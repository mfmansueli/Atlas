//
//  PromotedTokensTests.swift
//  AtlasTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Atlas

@Suite("Promoted tokens")
struct PromotedTokensTests {
    private static let metrics: [String: Double] = [
        "previewWidth": Metrics.promotedPreviewWidth,
        "previewMinPageWidth": Metrics.promotedPreviewMinPageWidth,
        "pictureSize": Metrics.promotedPictureSize,
        "pictureRadius": Metrics.promotedPictureRadius,
        "handleWidth": Metrics.promotedHandleWidth,
        "sheetWidth": Metrics.promotedSheetWidth,
        "sheetBodyMaxHeight": Metrics.promotedSheetBodyMaxHeight,
        "sheetPictureSize": Metrics.promotedSheetPictureSize,
        "sheetPictureRadius": Metrics.promotedSheetPictureRadius,
        "choicesMaxHeight": Metrics.promotedChoicesMaxHeight,
        "sheetButtonWidth": Metrics.promotedSheetButtonWidth,
    ]

    @Test func everySizeMatchesTheJSON() throws {
        let url = try #require(Bundle.main.url(forResource: "design-tokens", withExtension: "json"), "design-tokens.json is in the app")
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let group = try #require((object as? [String: Any])?["promoted"] as? [String: Any], "design-tokens.json has a promoted group")
        #expect(Set(group.keys.filter { !$0.hasPrefix("$") }) == Set(Self.metrics.keys))
        for (name, value) in Self.metrics {
            #expect((group[name] as? NSNumber)?.doubleValue == value, "\(name)")
        }
    }
}
