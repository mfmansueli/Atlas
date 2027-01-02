//
//  ChartLegendItem.swift
//  Atlas
//

import SwiftUI

/// One name in the legend under a chart: its colour's square and the name.
struct ChartLegendItem<Fill: ShapeStyle>: View {
    let title: String
    let fill: Fill

    var body: some View {
        HStack(spacing: Spacing.xxSmall) {
            ChartLegendSwatch(fill: fill)
            Text(title)
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
        }
    }
}
