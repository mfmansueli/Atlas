//
//  Metrics+ScreenshotsPreview.swift
//  Atlas
//

import CoreGraphics

/// Board 93A's Preview sheet: the App Store page as people see it, from
/// the Screenshots page.
extension Metrics {
    /// The sheet's width.
    static let screenshotsPreviewSheetWidth: CGFloat = 400
    /// The sheet's height in a tall window; it scrolls inside.
    static let screenshotsPreviewSheetMaxHeight: CGFloat = 760
    /// Room kept above and below the sheet, so it never outgrows the window
    /// (24 pt each side).
    static let screenshotsPreviewSheetWindowMargin: CGFloat = 48
}
