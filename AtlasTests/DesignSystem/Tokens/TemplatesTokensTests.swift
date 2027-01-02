//
//  TemplatesTokensTests.swift
//  Atlas
//

import CoreGraphics
import Foundation
import Testing
@testable import Atlas

@Suite("Landscape templates tokens")
struct TemplatesTokensTests {
    private static let metrics: [String: CGFloat] = [
        "galleryWidth": Metrics.templateGallerySize.width,
        "galleryHeight": Metrics.templateGallerySize.height,
        "lookWidth": Metrics.templateLookWidth,
        "makeWidth": Metrics.templateMakeWidth,
        "capturesHeight": Metrics.templateCapturesHeight,
        "capturesChrome": Metrics.templateCapturesChrome,
        "languagesWidth": Metrics.templateLanguagesWidth,
        "sheetMarginWidth": Metrics.templateSheetMargin.width,
        "sheetMarginHeight": Metrics.templateSheetMargin.height,
        "cardRadius": Metrics.templateCardRadius,
        "cardPadding": Metrics.templateCardPadding,
        "cardColumnGap": Metrics.templateCardColumnGap,
        "shotGap": Metrics.templateShotGap,
        "shotRadius": Metrics.templateShotRadius,
        "lookTileEdge": Metrics.lookTileEdge,
        "lookTilePadding": Metrics.lookTilePadding,
        "lookShotRadius": Metrics.lookShotRadius,
        "lookTileGap": Metrics.lookTileGap,
        "stepSize": Metrics.setupStepSize,
        "stepGap": Metrics.setupStepGap,
        "oneThingPictureWidth": Metrics.oneThingPictureWidth,
        "oneThingRowHeight": Metrics.oneThingRowHeight,
        "oneThingLabelWidth": Metrics.oneThingLabelWidth,
    ]

    @Test func everySizeMatchesTheJSON() throws {
        let url = try #require(Bundle.main.url(forResource: "design-tokens", withExtension: "json"), "design-tokens.json is in the app")
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let group = try #require((object as? [String: Any])?["templates"] as? [String: Any], "design-tokens.json has a templates group")
        #expect(Set(group.keys.filter { !$0.hasPrefix("$") }) == Set(Self.metrics.keys))
        for (name, value) in Self.metrics {
            #expect((group[name] as? NSNumber)?.doubleValue == Double(value), "\(name)")
        }
    }

    /// README-DS §34: a look is never a 62 pt thumbnail, 120 at least.
    @Test func threeLooksStayLargeInTheSmallestWindow() {
        let width = SheetFit.size(CGSize(width: Metrics.templateLookWidth, height: 0), in: CGSize(width: 860, height: 560)).width
        #expect((width - 2 * Spacing.xLarge - 2 * Metrics.lookTileGap) / 3 >= 120)
    }
}
