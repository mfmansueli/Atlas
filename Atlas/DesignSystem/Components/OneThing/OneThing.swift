//
//  OneThing.swift
//  Atlas
//

import SwiftUI

/// What to make when there's only one thing (README-DS §34): its picture,
/// its name and its details, with nothing to choose between.
struct OneThing<Picture: View, Rows: View>: View {
    let title: String
    @ViewBuilder var picture: () -> Picture
    /// `OneThingRow`s.
    @ViewBuilder var rows: () -> Rows

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.xLarge) {
            picture()
                .frame(width: Metrics.oneThingPictureWidth)
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .atlasTextStyle(.title3)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.bottom, Spacing.small)
                rows()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    OneThing(title: "Screenshots") {
        RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(Palette.fill2).aspectRatio(1.6, contentMode: .fit)
    } rows: {
        OneThingRow(label: "How many", value: "5, the number you have now", changeLabel: "Change how many") {}
        OneThingRow(label: "Size", value: "2880 × 1800 px")
    }
    .frame(width: 680)
    .padding()
}
