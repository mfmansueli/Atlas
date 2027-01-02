//
//  CatalogLooksSection.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Looks and the one thing to make (README-DS §34, board 119), drawn with
/// plain tiles where a screenshot goes.
struct CatalogLooksSection: View {
    @State private var chosen = 0
    private let looks = [
        ("Caption above window", "The look you have now"), ("Bold Stack", "Heavy type, leaning window"), ("Cinema", "Serif, on a deep color"),
    ]

    var body: some View {
        CatalogSection(
            title: "Looks and one thing to make",
            note: "Three columns, the same picture in each. With one thing to make there's no card to choose: its picture and its details."
        ) {
            VStack(alignment: .leading, spacing: Spacing.xLarge) {
                HStack(alignment: .top, spacing: Metrics.lookTileGap) {
                    ForEach(looks.indices, id: \.self) { index in
                        LookTile(
                            title: looks[index].0, line: looks[index].1, place: (index + 1, looks.count), isSelected: index == chosen,
                            action: { chosen = index }, picture: { picture(radius: Metrics.lookShotRadius) }
                        )
                    }
                }
                OneThing(title: "Screenshots") {
                    picture(radius: Radius.card)
                } rows: {
                    OneThingRow(label: "How many", value: "5, the number you have now", changeLabel: "Change how many") {}
                    OneThingRow(label: "Size", value: "2880 × 1800 px")
                }
            }
            .frame(maxWidth: Metrics.templateLookWidth)
        }
    }

    private func picture(radius: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(Palette.fill2)
            .aspectRatio(1.6, contentMode: .fit)
    }
}
#endif
