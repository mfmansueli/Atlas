//
//  WordPopularityCell.swift
//  Atlas
//

import SwiftUI

/// Apple's popularity: a small bar with its number, "No score", or a grey
/// line while it's read.
struct WordPopularityCell: View {
    let score: AppleAdsScore
    /// Try a Word shows the number alone.
    var showsBar = true

    var body: some View {
        switch score {
        case let .value(value):
            HStack(spacing: Metrics.popularityBarGap) {
                if showsBar {
                    MeterBar(fraction: Double(value) / 100, tint: Palette.accent, height: Metrics.popularityBarHeight)
                        .frame(width: Metrics.popularityBarWidth)
                        .accessibilityHidden(true)
                }
                Text(value, format: .number)
                    .monospacedDigit()
            }
        case .none:
            Text("No score", comment: "kind:status · Check Words, Apple has no popularity for the word")
                .foregroundStyle(Palette.label2)
        case .reading:
            SkeletonBlock(width: Metrics.popularityBarWidth, height: Metrics.skeletonCaptionLine, cornerRadius: Radius.flag)
        case .unread:
            Text(verbatim: "—")
                .foregroundStyle(Palette.label2)
        }
    }
}
