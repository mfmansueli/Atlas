//
//  Metrics+Results.swift
//  Atlas
//

import CoreGraphics

// README-DS §18.4 (board 98): a result's chart — design-tokens.json →
// results.
extension Metrics {
    /// The change's line, and the dashed one where it didn't change.
    static let resultChartLine: CGFloat = 2
    /// The places without the change: 4 on, 3 off.
    static let resultChartDash: [CGFloat] = [4, 3]
    /// The rule on the day the change went live.
    static let resultChartRule: CGFloat = 1
    /// Restore…'s confirmation sheet.
    static let resultRestoreSheetWidth: CGFloat = 460
    /// A result's details.
    static let resultDetailSheetWidth: CGFloat = 620
}
