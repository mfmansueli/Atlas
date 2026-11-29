//
//  TwoPathSkeletonCard.swift
//  Atlas
//

import SwiftUI

/// The two paths while Apple's store-page reports are read (board 95,
/// a-load), or while a left-out territory is taken out of the totals
/// (board 96, b-load): a grey skeleton under the line saying what's being
/// read. Static: no loop, nothing animates.
struct TwoPathSkeletonCard: View {
    let title: String
    let spoken: String

    var body: some View {
        Card {
            Text(title)
                .atlasTextStyle(.headline)
                .foregroundStyle(Palette.label2)
            HStack(spacing: Spacing.small) {
                ForEach(0..<4, id: \.self) { _ in
                    SkeletonBlock(height: Metrics.skeletonFunnelStageHeight, cornerRadius: Radius.field)
                }
            }
            .frame(minWidth: 0)
            ForEach(0..<3, id: \.self) { line in
                SkeletonLine(fraction: SkeletonPattern.cardFraction(line: line), height: Metrics.skeletonBodyLine)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(spoken))
        .accessibilityIdentifier("analytics.twoPath.loading")
    }
}
