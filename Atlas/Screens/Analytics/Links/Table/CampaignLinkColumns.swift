//
//  CampaignLinkColumns.swift
//  Atlas
//

import SwiftUI

/// One line of the links' table: Link and Opens share the width left by
/// Downloads and Copy, so every row's columns line up. Rows are as tall as
/// their tallest cell, and every cell is centred in them.
struct CampaignLinkColumns: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width
        let height = zip(subviews, Self.widths(in: width)).map { $0.sizeThatFits(ProposedViewSize(width: $1, height: nil)).height }.max() ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        var x = bounds.minX
        for (subview, width) in zip(subviews, Self.widths(in: bounds.width)) {
            subview.place(at: CGPoint(x: x, y: bounds.midY), anchor: .leading, proposal: ProposedViewSize(width: width, height: bounds.height))
            x += width + Spacing.small
        }
    }

    /// Link, Opens, Downloads, Copy.
    static func widths(in total: CGFloat) -> [CGFloat] {
        let shared = max(0, total - Metrics.linkDownloadsColumn - Metrics.linkCopyColumn - 3 * Spacing.small)
        let share = shared / (Metrics.linkNameShare + Metrics.linkOpensShare)
        return [share * Metrics.linkNameShare, share * Metrics.linkOpensShare, Metrics.linkDownloadsColumn, Metrics.linkCopyColumn]
    }
}
