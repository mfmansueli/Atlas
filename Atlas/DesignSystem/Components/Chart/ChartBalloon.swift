//
//  ChartBalloon.swift
//  Atlas
//

import SwiftUI

/// The tooltip beside the mark the pointer is over (README-DS §37): what the
/// mark stands for, its one number in large type, its series and a note when
/// the number could mislead. Lines wrap where the chart leaves it little
/// room. Nothing in it can be clicked.
struct ChartBalloon: View {
    let text: ChartBalloonText

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            VStack(alignment: .leading, spacing: 0) {
                Text(text.title)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                Text(text.value)
                    .atlasTextStyle(.title3)
                    .monospacedDigit()
                    .foregroundStyle(Palette.label)
            }
            if !text.rows.isEmpty {
                Grid(alignment: .leading, horizontalSpacing: Spacing.xSmall, verticalSpacing: Spacing.tiny) {
                    ForEach(text.rows) { row($0) }
                }
            }
            if let note = text.note {
                Text(note)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .modifier(ChartBalloonSurface())
    }

    private func row(_ row: ChartBalloonRow) -> some View {
        GridRow {
            ChartLegendSwatch(fill: row.fill)
            Text(row.name)
                .atlasTextStyle(.callout)
            Text(row.value)
                .atlasTextStyle(.callout)
                .monospacedDigit()
                .fixedSize()
                .gridColumnAlignment(.trailing)
        }
    }
}
