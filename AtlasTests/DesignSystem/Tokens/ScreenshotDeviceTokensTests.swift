//
//  ScreenshotDeviceTokensTests.swift
//  AtlasTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Atlas

/// Boards 115 and 117's sizes are the same in design-tokens.json and in the
/// module.
@Suite("Screenshot device tokens")
struct ScreenshotDeviceTokensTests {
    private static let values: [(path: [String], value: CGFloat)] = [
        (["setLine", "minHeight"], Metrics.screenshotSetLineMinHeight),
        (["setLine", "namesMinWidth"], Metrics.screenshotSetLineNamesMinWidth),
        (["thumbWidth", "mac"], Metrics.screenshotThumbWidthMac),
        (["thumbWidth", "visionPro"], Metrics.screenshotThumbWidthVisionPro),
        (["thumbWidth", "watch"], Metrics.screenshotThumbWidthWatch),
        (["thumbWidth", "appleTV"], Metrics.screenshotThumbWidthAppleTV),
        (["thumbWidth", "compact"], Metrics.screenshotThumbWidthCompact),
        (["thumbRadius"], Metrics.screenshotThumbRadius),
        (["thumbRadiusWatch"], Metrics.screenshotThumbRadiusWatch),
        (["stateGap"], Metrics.screenshotStateGap),
        (["rowGap"], Metrics.screenshotRowGap),
        (["stateRing"], Metrics.screenshotStateRing),
        (["number", "height"], Metrics.screenshotNumberHeight),
        (["number", "inset"], Metrics.screenshotNumberInset),
        (["number", "bottomInset"], Metrics.screenshotNumberBottomInset),
        (["addTileWidth"], Metrics.screenshotAddTileWidth),
        (["addTileWidthWatch"], Metrics.screenshotAddTileWidthWatch),
        (["captures", "importSheetWidth"], Metrics.captureImportSheetWidth),
        (["captures", "sizeSheetWidth"], Metrics.captureSizeSheetWidth),
        (["captures", "captionSheetWidth"], Metrics.captureCaptionSheetWidth),
        (["captures", "importListMaxHeight"], Metrics.captureImportListMaxHeight),
        (["captures", "flow", "watchRadius"], Metrics.captureFlowRadiusWatch),
        (["captures", "flow", "textMaxWidth"], Metrics.captureFlowTextMaxWidth),
        (["captures", "flow", "gap"], Metrics.captureFlowGap),
        (["captures", "empty", "textMaxWidth"], Metrics.captureEmptyTextMaxWidth),
        (["captures", "empty", "topPadding"], Metrics.captureEmptyTopPadding),
        (["captures", "empty", "bottomPadding"], Metrics.captureEmptyBottomPadding),
    ]

    private static let pairs: [(path: [String], width: CGFloat, height: CGFloat)] = [
        (["captures", "file", "watch"], Metrics.captureFileWidthWatch, Metrics.captureFileHeightWatch),
        (["captures", "file", "visionPro"], Metrics.captureFileWidthVision, Metrics.captureFileHeightVision),
        (["captures", "flow", "watch"], Metrics.captureFlowWidthWatch, Metrics.captureFlowHeightWatch),
        (["captures", "flow", "visionPro"], Metrics.captureFlowWidthVision, Metrics.captureFlowHeightVision),
        (["captures", "result"], Metrics.captureResultWidth, Metrics.captureResultHeight),
    ]

    @Test func everySizeMatchesTheJSON() throws {
        let url = try #require(Bundle.main.url(forResource: "design-tokens", withExtension: "json"), "design-tokens.json is in the app")
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any]
        let screenshots = try #require(object?["screenshots"] as? [String: Any], "design-tokens.json has a screenshots group")
        func read(_ path: [String]) -> Any? {
            path.reduce(screenshots as Any?) { ($0 as? [String: Any])?[$1] }
        }
        for (path, value) in Self.values {
            #expect((read(path) as? NSNumber)?.doubleValue == Double(value), "\(path.joined(separator: "."))")
        }
        for (path, width, height) in Self.pairs {
            #expect((read(path) as? [NSNumber])?.map(\.doubleValue) == [Double(width), Double(height)], "\(path.joined(separator: "."))")
        }
    }
}
