//
//  SubmitSheetLayout.swift
//  Atlas
//

import SwiftUI

/// Header, list and footer: as tall as they are, up to `maxHeight`, and
/// then only the list gets shorter and scrolls.
struct SubmitSheetLayout: Layout {
    let maxHeight: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let width = proposal.width ?? 0
        return CGSize(width: width, height: heights(subviews, width: width).reduce(0, +))
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        var top = bounds.minY
        for (subview, height) in zip(subviews, heights(subviews, width: bounds.width)) {
            subview.place(at: CGPoint(x: bounds.minX, y: top), proposal: ProposedViewSize(width: bounds.width, height: height))
            top += height
        }
    }

    /// The middle one gives way.
    private func heights(_ subviews: Subviews, width: CGFloat) -> [CGFloat] {
        var heights = subviews.map { $0.sizeThatFits(ProposedViewSize(width: width, height: nil)).height }
        guard heights.count == 3 else { return heights }
        heights[1] = min(heights[1], max(maxHeight - heights[0] - heights[2], 0))
        return heights
    }
}
