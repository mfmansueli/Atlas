//
//  VersionTabButton.swift
//  Atlas
//

import SwiftUI

/// One version's tab: its symbol, its name, and its number with where it
/// is. The one in view is lifted off the track.
struct VersionTabButton: View {
    let item: VersionTabItem
    let isSelected: Bool
    /// Only as wide as its words, for the smallest window.
    var isCompact = false
    let select: () -> Void

    @Environment(\.colorSchemeContrast) private var contrast
    @State private var isHovered = false

    var body: some View {
        Button(action: select) {
            HStack(spacing: Metrics.versionTabIconGap) {
                Image(systemName: item.symbol)
                    .font(.system(size: Metrics.versionTabIcon))
                    .foregroundStyle(symbolColor)
                VStack(alignment: .leading, spacing: Metrics.versionBarTextSpacing) {
                    Text(item.title)
                        .atlasTextStyle(.headline)
                        .foregroundStyle(Palette.label)
                    Text(item.line)
                        .atlasTextStyle(.callout)
                        .monospacedDigit()
                        .foregroundStyle(isSelected ? Palette.label : Palette.label2)
                }
            }
            .padding(.leading, isCompact ? Spacing.small : Spacing.medium)
            .padding(.trailing, isCompact ? Spacing.small : Spacing.large)
            .frame(minWidth: isCompact ? 0 : Metrics.versionTabMinWidth, minHeight: Metrics.versionTabHeight, alignment: .leading)
            .background {
                if isSelected {
                    shape.fill(Palette.knob).depth(.card)
                } else if isHovered {
                    shape.fill(Palette.fill1)
                }
            }
            .overlay {
                if isSelected { shape.strokeBorder(edge, lineWidth: contrast == .increased ? Metrics.versionEdgeContrast : Metrics.versionEdge) }
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        // The tabs are one stop for the keyboard, not two.
        .focusable(false)
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(item.accessibilityText))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, select)
        .accessibilityIdentifier("storePage.versionTab.\(item.tab == .live ? "live" : "next")")
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Metrics.versionTabRadius, style: .continuous)
    }

    private var edge: Color { contrast == .increased ? Palette.separator2 : Palette.separator }

    private var symbolColor: Color {
        switch item.tab {
        case .live: Palette.ok
        case .next: isSelected ? Palette.accentText : Palette.label2
        }
    }
}
