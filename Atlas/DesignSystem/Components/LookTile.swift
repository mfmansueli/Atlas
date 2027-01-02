//
//  LookTile.swift
//  Atlas
//

import SwiftUI

/// One look of a short list (README-DS §34): the same picture in each,
/// with a radio, its name and a few words under it. The whole tile is the
/// button.
struct LookTile<Picture: View>: View {
    let title: String
    let line: String
    /// 1 of 3.
    let place: (number: Int, count: Int)
    let isSelected: Bool
    var identifier = ""
    let action: () -> Void
    @ViewBuilder var picture: () -> Picture

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: Spacing.small) {
                let shape = RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                picture()
                    .padding(Metrics.lookTilePadding)
                    .background(Palette.fill1, in: shape)
                    .overlay {
                        shape.strokeBorder(isSelected ? Palette.accent : Palette.separator, lineWidth: isSelected ? Metrics.lookTileEdge : 0.5)
                    }
                HStack(alignment: .firstTextBaseline, spacing: Spacing.xSmall) {
                    Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                        .foregroundStyle(isSelected ? Palette.accent : Palette.label2)
                    VStack(alignment: .leading, spacing: Spacing.tiny) {
                        Text(title).atlasTextStyle(.headline)
                        Text(line).atlasTextStyle(.callout).foregroundStyle(Palette.label2)
                    }
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text("\(place.number) of \(place.count), \(line)", comment: "kind:accessibility-label · a look's place in the list, then a few words"))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, action)
        .accessibilityIdentifier(identifier)
    }
}

#Preview {
    HStack(alignment: .top, spacing: Metrics.lookTileGap) {
        ForEach(1..<4) { number in
            LookTile(title: "Bold Stack", line: "Heavy type, leaning window", place: (number, 3), isSelected: number == 2, action: {}, picture: {
                RoundedRectangle(cornerRadius: Metrics.lookShotRadius, style: .continuous).fill(Palette.fill2).aspectRatio(1.6, contentMode: .fit)
            })
        }
    }
    .frame(width: 780)
    .padding()
}
