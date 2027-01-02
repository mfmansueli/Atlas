//
//  ChartLegendSwatch.swift
//  Atlas
//

import SwiftUI

/// The small square that ties a chart's colour to its name, in the legend
/// and in a balloon.
struct ChartLegendSwatch<Fill: ShapeStyle>: View {
    let fill: Fill

    var body: some View {
        RoundedRectangle(cornerRadius: Radius.flag / 2)
            .fill(fill)
            .frame(width: Spacing.small, height: Spacing.small)
            .accessibilityHidden(true)
    }
}
