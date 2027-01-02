//
//  ChartBalloonPlacement.swift
//  Atlas
//

import CoreGraphics

/// Where a chart's balloon goes: beside the bar it describes, on the side
/// with more room, so it never covers that bar or leaves the chart.
/// Measured from the plot's leading edge.
struct ChartBalloonPlacement: Equatable {
    enum Side: Equatable {
        case leading, trailing
    }

    let side: Side
    /// The room beside the bar: where it starts, and how wide it is.
    let x: CGFloat
    let width: CGFloat

    /// `bar` in a plot `plotWidth` wide.
    init(bar: ClosedRange<CGFloat>, plotWidth: CGFloat, gap: CGFloat = Spacing.small) {
        if (bar.lowerBound + bar.upperBound) / 2 <= plotWidth / 2 {
            side = .trailing
            x = bar.upperBound + gap
            width = max(0, plotWidth - x)
        } else {
            side = .leading
            x = 0
            width = max(0, bar.lowerBound - gap)
        }
    }
}
