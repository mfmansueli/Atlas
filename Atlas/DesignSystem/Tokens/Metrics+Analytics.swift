//
//  Metrics+Analytics.swift
//  Atlas
//

import CoreGraphics

/// Analytics' sizes (board 92, README-DS §16; design-tokens.json →
/// analytics): where Break It Down folds, how tall After Changes' chart is,
/// when its three results stack, and the room a table's names keep.
extension Metrics {
    /// Under this width Break It Down hides the counts (Impressions,
    /// Downloads, Starts) and the inspector slides over the table from the
    /// right instead of squeezing it.
    static let breakdownCompactWidth: CGFloat = 940
    /// Break It Down's footer is never measured narrower than this: its
    /// legend wraps, and at SwiftUI's near-zero minimum-size probe it
    /// stacked ~800 pt tall and pushed the page past the window.
    static let breakdownFooterMinWidth: CGFloat = 280
    /// After Changes' chart of the measured step around the push.
    static let changeChartHeight: CGFloat = 200
    /// Under this width of the result, its three numbers (the step, the
    /// counts, the difference) stack in one column: at 860 pt they do.
    static let changeResultsRowWidth: CGFloat = 640
    /// Two tables sit side by side only when each gets this much: a name
    /// beside three columns still keeps `analyticsNameMinWidth`.
    static let analyticsTableMinWidth: CGFloat = 440
    /// A table's first column, the name, never gets less: the other columns
    /// shrink, and the name wraps.
    static let analyticsNameMinWidth: CGFloat = 120
    /// The Analytics tile at the start of the "From Analytics" bar.
    static let analyticsOriginTile: CGFloat = 22
}
