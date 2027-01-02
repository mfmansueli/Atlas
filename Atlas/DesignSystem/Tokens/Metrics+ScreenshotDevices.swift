//
//  Metrics+ScreenshotDevices.swift
//  Atlas
//

import CoreGraphics

/// The devices on the Screenshots page (boards 94 and 115): each device's
/// thumbnail width (its height follows the device's proportions), the empty
/// slot at the end of the set, the set's line and the Sizes popover.
extension Metrics {
    /// iPhone: App Preview and five screenshots fit in one row at 1200 pt.
    static let screenshotThumbWidthIPhone: CGFloat = 112
    static let screenshotThumbWidthIPhoneDuoOuter: CGFloat = 150
    static let screenshotThumbWidthIPhoneDuoInner: CGFloat = 156
    static let screenshotThumbWidthIPad: CGFloat = 150
    static let screenshotThumbWidthMac: CGFloat = 232
    static let screenshotThumbWidthVisionPro: CGFloat = 248
    static let screenshotThumbWidthWatch: CGFloat = 124
    static let screenshotThumbWidthAppleTV: CGFloat = 248
    /// Mac, Apple Vision Pro and Apple TV in a small window: three in a row.
    static let screenshotThumbWidthCompact: CGFloat = 186
    /// The corner of a screenshot that lies down, and Apple Watch's.
    static let screenshotThumbRadius: CGFloat = 10
    static let screenshotThumbRadiusWatch: CGFloat = 22
    /// Between a screenshot and its state, and between two rows of them.
    static let screenshotStateGap: CGFloat = 7
    static let screenshotRowGap: CGFloat = 14
    /// Its number: the capsule's height, from the top left corner, and from
    /// the bottom on Apple Watch.
    static let screenshotNumberHeight: CGFloat = 18
    static let screenshotNumberInset: CGFloat = 7
    static let screenshotNumberBottomInset: CGFloat = 6
    /// The edge of "Caption suggested" and "Not pushed".
    static let screenshotStateRing: CGFloat = 2.5
    /// "5 more allowed · Drop PNG or JPEG files here · Add Files…".
    static let screenshotAddTileWidth: CGFloat = 112
    static let screenshotAddTileWidthWatch: CGFloat = 142
    /// The empty slot's dashed edge.
    static let dropZoneLineWidth: CGFloat = 1
    static let dropZoneDash: [CGFloat] = [4, 3]
    /// The set's line (README-DS §30), and the page width under which it
    /// shows Make Screenshots… and Preview as icons.
    static let screenshotSetLineMinHeight: CGFloat = 32
    static let screenshotSetLineNamesMinWidth: CGFloat = 760
    /// The Sizes popover beside the device's line.
    static let screenshotSizesPopoverWidth: CGFloat = 380
}
