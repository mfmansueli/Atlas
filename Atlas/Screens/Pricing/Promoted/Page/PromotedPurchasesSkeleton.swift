//
//  PromotedPurchasesSkeleton.swift
//  Atlas
//

import SwiftUI

/// The list's shape while the promoted purchases are read.
struct PromotedPurchasesSkeleton: View {
    var body: some View {
        Card {
            SkeletonRows(
                count: 3, tile: CGSize(width: Metrics.promotedPictureSize, height: Metrics.promotedPictureSize), tileRadius: Metrics.promotedPictureRadius,
                rowHeight: Metrics.promotedPictureSize + Spacing.xLarge, trailingCells: 1, showsDividers: true
            )
        }
        .loadingSkeleton(
            LoadingMessage(spoken: String(localized: "Loading the promoted purchases", comment: "kind:accessibility-label")),
            identifier: "pricing.promoted.loading"
        )
    }
}
