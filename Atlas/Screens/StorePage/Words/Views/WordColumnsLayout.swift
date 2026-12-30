//
//  WordColumnsLayout.swift
//  Atlas
//

import SwiftUI

/// A row's columns in the words' table: the word first, a little wider,
/// then the others with the same width, so every row lines up without
/// measuring the others. Popularity keeps room for its bar and number.
struct WordColumnsLayout: Layout {
    /// Popularity comes after the word.
    var hasPopularity = false
    /// The first column is one of the numbers (Try a Word), not the word.
    var isEven = false

    /// The columns' widths in `width`, for `count` columns.
    func widths(in width: CGFloat, count: Int) -> [CGFloat] {
        guard count > 0 else { return [] }
        let shares = (0..<count).map { $0 == 0 && !isEven ? Metrics.wordColumnShare : 1 }
        let popularity = isEven ? 0 : 1
        let total = shares.reduce(0, +)
        let even = shares.map { width * $0 / total }
        guard hasPopularity, even.indices.contains(popularity), even[popularity] < Metrics.popularityColumnMinWidth, count > 1 else { return even }
        let kept = min(Metrics.popularityColumnMinWidth, width)
        let rest = total - shares[popularity]
        return shares.enumerated().map { index, share in index == popularity ? kept : (width - kept) * share / rest }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let ideal = subviews.map { $0.sizeThatFits(.unspecified).width }.reduce(0, +)
        let width = proposal.width.map { $0.isFinite ? $0 : ideal } ?? ideal
        let heights = zip(subviews, widths(in: width, count: subviews.count)).map { $0.sizeThatFits(ProposedViewSize(width: $1, height: nil)).height }
        return CGSize(width: width, height: heights.max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        var x = bounds.minX
        for (subview, width) in zip(subviews, widths(in: bounds.width, count: subviews.count)) {
            subview.place(at: CGPoint(x: x, y: bounds.midY), anchor: .leading, proposal: ProposedViewSize(width: width, height: nil))
            x += width
        }
    }
}
