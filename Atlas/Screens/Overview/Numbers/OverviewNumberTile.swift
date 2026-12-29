//
//  OverviewNumberTile.swift
//  Atlas
//

import SwiftUI

/// One number of "How Alba is doing". Click it for its view in Analytics.
struct OverviewNumberTile: View {
    let content: OverviewNumberTileContent
    let isNarrow: Bool
    let onOpen: () -> Void

    @State private var isHovered = false
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(content.title)
                    .atlasTextStyle(.headline)
                value
                caption
                Spacer(minLength: 0)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(.vertical, isNarrow ? Spacing.medium : Metrics.overviewTilePadding)
            .padding(.horizontal, isNarrow ? Spacing.medium : Spacing.large)
            .background(isHovered ? Palette.fill1 : .clear)
            .background(Palette.raised)
            .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(contrast == .increased ? Palette.separator2 : Palette.separator, lineWidth: contrast == .increased ? 1 : 0.5)
            }
            .depth(.card)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityLabel(Text(content.accessibilityText))
        .accessibilityHint(Text(String(localized: "Opens Analytics", comment: "kind:accessibility-label · what clicking an Overview number does")))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("overview.number.\(content.kind.rawValue)")
    }

    private var value: some View {
        valueText
            .atlasTextStyle(valueStyle)
            .fontWeight(.semibold)
            .monospacedDigit()
            .foregroundStyle(content.isQuiet ? Palette.label2 : Palette.label)
    }

    private var valueText: Text {
        guard let old = content.oldValue else { return Text(verbatim: content.value) }
        return Text("\(Text(verbatim: "\(old) → ").foregroundStyle(Palette.label2))\(Text(verbatim: content.value))")
    }

    private var valueStyle: AtlasTextStyle {
        if content.isQuiet { return isNarrow ? .title3 : .title2 }
        return isNarrow ? .title1 : .largeTitle
    }

    private var caption: some View {
        captionText
            .atlasTextStyle(.callout)
            .foregroundStyle(Palette.label2)
    }

    private var captionText: Text {
        guard let warning = content.warning else { return Text(verbatim: content.caption) }
        return Text("\(Text(verbatim: warning).foregroundStyle(Palette.warn).fontWeight(.semibold)) \(Text(verbatim: content.caption))")
    }
}
