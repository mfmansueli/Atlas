//
//  PageTestSkeleton.swift
//  Atlas
//

import SwiftUI

/// The page test while it's read: two cards and the rows under them, grey.
struct PageTestSkeleton: View {
    let isCompact: Bool

    private var height: CGFloat { isCompact ? Metrics.pageTestShotCompactHeight : Metrics.pageTestShotHeight }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            AdaptiveGridLayout(minimumWidth: Metrics.pageTestCardMinWidth, spacing: Metrics.pageTestCardGap, fillsRow: true) {
                ForEach(0..<2, id: \.self) { _ in card }
            }
            SkeletonCard(height: nil, lines: 2)
        }
        .loadingSkeleton(LoadingCopy.pageTest, identifier: "pageTest.loading")
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: Metrics.pageTestCardSpacing) {
            SkeletonLine(fraction: SkeletonPattern.cardTitle, height: Metrics.skeletonTitleLine)
            SkeletonLine(height: height)
            SkeletonLine(fraction: SkeletonPattern.cardFraction(line: 0), height: Metrics.skeletonCaptionLine)
        }
        .padding(Metrics.pageTestCardPadding)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(Palette.raised, in: RoundedRectangle(cornerRadius: Metrics.pageTestCardRadius, style: .continuous))
        .cardOutline(cornerRadius: Metrics.pageTestCardRadius)
    }
}
