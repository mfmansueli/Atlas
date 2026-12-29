//
//  Metrics+Overview.swift
//  Atlas
//

import CoreGraphics

/// README-DS §19 (board 105): the Overview page's sizes, the same as
/// `design-tokens.json → overview`.
extension Metrics {
    /// The page is never wider than this, and centred.
    static let overviewPageWidth: CGFloat = 760
    /// A page narrower than this stacks the version card's button under its
    /// text and draws the three numbers smaller.
    static let overviewNarrowWidth: CGFloat = 700
    /// The version card's edges, above and below its text.
    static let overviewCardPadding: CGFloat = 18
    /// The version card's three steps: the circle and the line between two.
    static let overviewStepSize: CGFloat = 18
    static let overviewStepLine: CGFloat = 34
    static let overviewStepLineNarrow: CGFloat = 16
    static let overviewStepLineThickness: CGFloat = 1.5
    /// A number's tile, above and below its text; Spacing.medium when the
    /// page is narrow.
    static let overviewTilePadding: CGFloat = 14
    /// A row's round lead and its symbol.
    static let overviewLeadSize: CGFloat = 26
    static let overviewLeadSymbol: CGFloat = 14
    /// A row's hover and focus shape reaches this far past its text.
    static let overviewRowInset: CGFloat = 8
    /// An open row's text is never wider than this.
    static let overviewDetailWidth: CGFloat = 600
    /// The space under the last block, clear of the Autopilot bar.
    static let overviewPageBottom: CGFloat = 90
    /// QuestionSheet: the sheet, its progress parts, a choice and its radio.
    static let questionSheetWidth: CGFloat = 560
    static let questionProgressHeight: CGFloat = 5
    static let questionChoiceHeight: CGFloat = 48
    static let questionRadioSize: CGFloat = 16
    static let questionChoiceEdge: CGFloat = 1.5
    /// Where App Review's message is pasted.
    static let rejectionMessageHeight: CGFloat = 180
    /// The version card while it loads: its three steps, title and line.
    static let overviewSkeletonCardHeight: CGFloat = 148
    static let overviewSkeletonTileHeight: CGFloat = 104
}
