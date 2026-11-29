//
//  OfferResultsSkeleton.swift
//  Atlas
//

import SwiftUI

/// Pricing → Results while Apple's subscription reports are read: the
/// trials card's shape in grey, static (non-AI loading, README-DS §7), and
/// the table's card under it.
struct OfferResultsSkeleton: View {
    static var loadingText: String {
        String(localized: "Reading Apple’s subscription reports…", comment: "kind:loading")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            Card {
                Text(String(localized: "Trials", comment: "kind:title"))
                    .atlasTextStyle(.title3)
                Text(Self.loadingText)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                AdaptiveGridLayout(minimumWidth: Metrics.metricTileMinWidth, spacing: Spacing.small) {
                    ForEach(0..<3, id: \.self) { _ in
                        SkeletonCard(height: nil, lines: 2)
                    }
                }
            }
            SkeletonCard(height: nil, lines: 4)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(Self.loadingText))
        .accessibilityIdentifier("pricing.offerResults.loading")
    }
}
