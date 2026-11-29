//
//  Metrics+TwoPathFunnel.swift
//  Atlas
//

import CoreGraphics

/// README-DS §18.1 (board 95): the two-path funnel's sizes, the same as
/// `design-tokens.json → analyticsOverview`.
extension Metrics {
    /// The coloured rule on the left of a path's box (analytics.page,
    /// analytics.search) and the split bar's height.
    static let twoPathRule: CGFloat = 3
    /// The split bar under Downloads: 19 from the page, 9 from search.
    static let twoPathSplitBar: CGFloat = 6
    /// A box of the funnel is never narrower than this; under four of them
    /// side by side the boxes stack.
    static let twoPathBoxMinWidth: CGFloat = 150
    /// Under this width of By source, Impressions and Page views hide.
    static let sourceTableCompactWidth: CGFloat = 700
    /// "Downloads per day".
    static let twoPathChartHeight: CGFloat = 150
}
