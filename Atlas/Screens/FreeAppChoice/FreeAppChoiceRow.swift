//
//  FreeAppChoiceRow.swift
//  Atlas
//

import SwiftUI

/// One app on “Which app is yours to manage on Free?”: a radio, the icon,
/// the name in Headline, what waits in Callout, and “Most active” on the
/// app with the most waiting. The whole row is the button.
struct FreeAppChoiceRow: View {
    let option: FreeAppOption
    let isSelected: Bool
    let isMostActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.medium) {
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(isSelected ? Palette.accent : Palette.label2)
                    .accessibilityHidden(true)
                AppIconTile(name: option.name, icon: option.icon, size: Metrics.freeAppIcon)
                VStack(alignment: .leading, spacing: Spacing.tiny) {
                    Text(option.name)
                        .atlasTextStyle(.headline)
                        .lineLimit(1)
                    if let line = FreeAppChoice.line(for: option) {
                        Text(line)
                            .atlasTextStyle(.callout)
                            .foregroundStyle(Palette.label2)
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if isMostActive {
                    Pill(text: String(localized: "Most active", comment: "kind:pill"), style: .accent)
                }
            }
            .padding(.horizontal, Spacing.medium)
            .frame(minHeight: Metrics.loopRowMinHeight)
            .background(isSelected ? Palette.accentTint : .clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(FreeAppChoice.accessibilityText(for: option)))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("freeApp.row.\(option.id)")
    }
}
