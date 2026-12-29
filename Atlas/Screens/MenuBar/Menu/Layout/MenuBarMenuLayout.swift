//
//  MenuBarMenuLayout.swift
//  Atlas
//

import SwiftUI

/// The menu's column: the status, the list and the commands, one under the
/// other, never taller than `maxHeight`. The list (`Scrolls`) gives way:
/// it takes its content's height while there's room, then what's left, so
/// Open Atlas and Quit are always on screen.
struct MenuBarMenuLayout: Layout {
    var maxHeight: CGFloat = .infinity

    /// Marks the part that scrolls.
    struct Scrolls: LayoutValueKey {
        static let defaultValue = false
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let width = proposal.width ?? subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        return CGSize(width: width, height: heights(of: subviews, width: width).reduce(0, +))
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        var y = bounds.minY
        for (subview, height) in zip(subviews, heights(of: subviews, width: bounds.width)) {
            subview.place(at: CGPoint(x: bounds.minX, y: y), proposal: ProposedViewSize(width: bounds.width, height: height))
            y += height
        }
    }

    private func heights(of subviews: Subviews, width: CGFloat) -> [CGFloat] {
        let ideal = subviews.map { $0.sizeThatFits(ProposedViewSize(width: width, height: nil)).height }
        return Self.heights(ideal: ideal, scrolling: subviews.firstIndex { $0[Scrolls.self] }, maxHeight: maxHeight)
    }

    /// Each part's height: its own, but the scrolling one gets at most what
    /// the others leave of `maxHeight`.
    static func heights(ideal: [CGFloat], scrolling: Int?, maxHeight: CGFloat) -> [CGFloat] {
        guard let scrolling else { return ideal }
        var heights = ideal
        let others = ideal.reduce(0, +) - ideal[scrolling]
        heights[scrolling] = min(ideal[scrolling], max(0, maxHeight - others))
        return heights
    }
}
