//
//  Metrics+DevicePreview.swift
//  Atlas
//

import SwiftUI

/// README-DS §31 (board 116): Preview for an app without an iPhone
/// version, the same as `design-tokens.json → devicePreview`.
extension Metrics {
    // MARK: - The sheet

    static let watchPreviewSheetWidth: CGFloat = 720
    static let landscapePreviewSheetWidth: CGFloat = 820
    /// Either page's sheet in a narrow or short window.
    static let devicePreviewSmallSheetWidth: CGFloat = 584
    /// Under this width or height of the window the sheet and its
    /// screenshots are the small ones.
    static let devicePreviewWideWindow: CGFloat = 996
    static let devicePreviewTallWindow: CGFloat = 660
    /// What the title, Now · After the Push and the footer take.
    static let devicePreviewFrameHeight: CGFloat = 172
    static let devicePreviewHairline: CGFloat = 0.5
    /// The accent's edge on a screenshot that isn't pushed yet.
    static let devicePreviewNewEdge: CGFloat = 2.5
    /// The dashed slot of a page without screenshots.
    static let devicePreviewSlotStroke = StrokeStyle(lineWidth: 1, dash: [4, 3])

    // MARK: - Apple Watch

    /// The page at the size of the wrist, inside its edge.
    static let watchPageSize = CGSize(width: 211, height: 257)
    static let watchPageRadius: CGFloat = 46
    static let watchPageEdge: CGFloat = 8
    /// The page with its edge.
    static let watchPageOuterSize = CGSize(
        width: watchPageSize.width + 2 * watchPageEdge, height: watchPageSize.height + 2 * watchPageEdge
    )
    /// Show Larger: one and a half times the size on the wrist.
    static let watchPageLargerScale: CGFloat = 1.5
    static let watchPageBottomPadding: CGFloat = 26
    /// What the time and Back keep from the round corners.
    static let watchPageTopInset: CGFloat = 14
    static let watchPageIcon: CGFloat = 38
    static let watchPageIconGap: CGFloat = 9
    static let watchPageGetHeight: CGFloat = 34
    static let watchPageShot = CGSize(width: 112, height: 136)
    static let watchPageShotRadius: CGFloat = 16
    static let watchPageShotGap: CGFloat = 7
    static let watchPageSlotHeight: CGFloat = 96
    static let watchPageNewEdge: CGFloat = 2
    /// Between the page and what's beside it.
    static let watchPreviewGap: CGFloat = 26
    static let watchPreviewGapSmall: CGFloat = 18
    /// The list of every screenshot beside the page.
    static let watchPreviewListShot = CGSize(width: 70, height: 85)
    static let watchPreviewListShotSmall = CGSize(width: 58, height: 70.5)
    static let watchPreviewListShotRadius: CGFloat = 12
    static let watchPreviewListGap: CGFloat = 9

    // MARK: - Mac and Apple Vision Pro

    static let macPageShot = CGSize(width: 320, height: 200)
    static let macPageShotSmall = CGSize(width: 240, height: 150)
    static let macPageShotRadius: CGFloat = 10
    static let visionPageShot = CGSize(width: 355, height: 200)
    static let visionPageShotSmall = CGSize(width: 267, height: 150)
    static let visionPageShotRadius: CGFloat = 18
    static let landscapePageShotGap: CGFloat = 10
    static let landscapePageGap: CGFloat = 14
    static let landscapePageTopPadding: CGFloat = 18
    static let landscapePageIcon: CGFloat = 64
    static let landscapePageGetHeight: CGFloat = 28
    static let landscapePageGetPadding: CGFloat = 18
    /// The description's opening, as the App Store shows before "more".
    static let landscapePageDescriptionLines = 3
}
