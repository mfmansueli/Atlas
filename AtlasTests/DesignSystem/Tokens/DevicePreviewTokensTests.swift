//
//  DevicePreviewTokensTests.swift
//  AtlasTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Atlas

/// Rule zero: board 116's sizes in `Metrics` are the ones
/// `design-tokens.json → devicePreview` holds.
@Suite("Device preview tokens")
struct DevicePreviewTokensTests {
    private static let metrics: [String: CGFloat] = [
        "watchSheetWidth": Metrics.watchPreviewSheetWidth,
        "landscapeSheetWidth": Metrics.landscapePreviewSheetWidth,
        "smallSheetWidth": Metrics.devicePreviewSmallSheetWidth,
        "wideWindow": Metrics.devicePreviewWideWindow,
        "tallWindow": Metrics.devicePreviewTallWindow,
        "frameHeight": Metrics.devicePreviewFrameHeight,
        "hairline": Metrics.devicePreviewHairline,
        "newEdge": Metrics.devicePreviewNewEdge,
        "watchPageWidth": Metrics.watchPageSize.width,
        "watchPageHeight": Metrics.watchPageSize.height,
        "watchPageRadius": Metrics.watchPageRadius,
        "watchPageEdge": Metrics.watchPageEdge,
        "watchPageLargerScale": Metrics.watchPageLargerScale,
        "watchPageBottomPadding": Metrics.watchPageBottomPadding,
        "watchPageTopInset": Metrics.watchPageTopInset,
        "watchPageIcon": Metrics.watchPageIcon,
        "watchPageIconGap": Metrics.watchPageIconGap,
        "watchPageGetHeight": Metrics.watchPageGetHeight,
        "watchPageShotWidth": Metrics.watchPageShot.width,
        "watchPageShotHeight": Metrics.watchPageShot.height,
        "watchPageShotRadius": Metrics.watchPageShotRadius,
        "watchPageShotGap": Metrics.watchPageShotGap,
        "watchPageSlotHeight": Metrics.watchPageSlotHeight,
        "watchPageNewEdge": Metrics.watchPageNewEdge,
        "watchGap": Metrics.watchPreviewGap,
        "watchGapSmall": Metrics.watchPreviewGapSmall,
        "listShotWidth": Metrics.watchPreviewListShot.width,
        "listShotHeight": Metrics.watchPreviewListShot.height,
        "listShotSmallWidth": Metrics.watchPreviewListShotSmall.width,
        "listShotSmallHeight": Metrics.watchPreviewListShotSmall.height,
        "listShotRadius": Metrics.watchPreviewListShotRadius,
        "listGap": Metrics.watchPreviewListGap,
        "macShotWidth": Metrics.macPageShot.width,
        "macShotHeight": Metrics.macPageShot.height,
        "macShotSmallWidth": Metrics.macPageShotSmall.width,
        "macShotSmallHeight": Metrics.macPageShotSmall.height,
        "macShotRadius": Metrics.macPageShotRadius,
        "visionShotWidth": Metrics.visionPageShot.width,
        "visionShotHeight": Metrics.visionPageShot.height,
        "visionShotSmallWidth": Metrics.visionPageShotSmall.width,
        "visionShotSmallHeight": Metrics.visionPageShotSmall.height,
        "visionShotRadius": Metrics.visionPageShotRadius,
        "landscapeShotGap": Metrics.landscapePageShotGap,
        "landscapeGap": Metrics.landscapePageGap,
        "landscapeTopPadding": Metrics.landscapePageTopPadding,
        "landscapeIcon": Metrics.landscapePageIcon,
        "landscapeGetHeight": Metrics.landscapePageGetHeight,
        "landscapeGetPadding": Metrics.landscapePageGetPadding,
        "landscapeDescriptionLines": CGFloat(Metrics.landscapePageDescriptionLines),
    ]

    @Test func everySizeMatchesTheJSON() throws {
        let url = try #require(Bundle.main.url(forResource: "design-tokens", withExtension: "json"), "design-tokens.json is in the app")
        let tokens = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let preview = try #require(tokens["devicePreview"] as? [String: Any], "design-tokens.json has a devicePreview group")
        #expect(Set(preview.keys.filter { !$0.hasPrefix("$") }) == Set(Self.metrics.keys))
        for (name, value) in Self.metrics {
            let number = try #require(preview[name] as? NSNumber, "\(name) is a number")
            #expect(CGFloat(number.doubleValue) == value, "\(name)")
        }
    }
}
