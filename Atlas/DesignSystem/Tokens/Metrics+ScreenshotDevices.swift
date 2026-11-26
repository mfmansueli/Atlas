//
//  Metrics+ScreenshotDevices.swift
//  Atlas
//

import CoreGraphics

/// Board 94's devices on the Screenshots page: each device's thumbnail
/// width (its height follows the device's proportions), the empty slot at
/// the end of the set and the Sizes popover.
extension Metrics {
    /// iPhone: App Preview and five screenshots fit in one row at 1200 pt.
    static let screenshotThumbWidthIPhone: CGFloat = 112
    static let screenshotThumbWidthIPhoneDuoOuter: CGFloat = 150
    static let screenshotThumbWidthIPhoneDuoInner: CGFloat = 156
    static let screenshotThumbWidthIPad: CGFloat = 150
    static let screenshotThumbWidthMac: CGFloat = 220
    static let screenshotThumbWidthVisionPro: CGFloat = 250
    static let screenshotThumbWidthWatch: CGFloat = 112
    static let screenshotThumbWidthAppleTV: CGFloat = 250
    /// "5 more allowed · Drop PNG or JPEG files here · Add Files…".
    static let screenshotAddTileWidth: CGFloat = 112
    /// The empty slot's dashed edge.
    static let dropZoneLineWidth: CGFloat = 1
    static let dropZoneDash: [CGFloat] = [4, 3]
    /// The Sizes popover beside the device's line.
    static let screenshotSizesPopoverWidth: CGFloat = 380
}
