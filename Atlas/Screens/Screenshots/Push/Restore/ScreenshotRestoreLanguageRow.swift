//
//  ScreenshotRestoreLanguageRow.swift
//  Atlas
//

import SwiftUI

/// A language in Restore previous screenshots: its flag, name and how many
/// screenshots come back. Choosing it shows them.
struct ScreenshotRestoreLanguageRow: View {
    let page: ScreenshotRestorePage
    let note: String
    let isSelected: Bool
    /// In the list at the left it's as wide as the list, in the strip on top
    /// as wide as its words.
    let fillsWidth: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: Spacing.small) {
                FlagTile(regionCode: page.locale.regionCode)
                VStack(alignment: .leading, spacing: Spacing.tiny) {
                    Text(page.locale.name)
                        .atlasTextStyle(.headline)
                        .lineLimit(1)
                    Text(note)
                        .atlasTextStyle(.subheadline)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if fillsWidth { Spacer(minLength: 0) }
            }
            .padding(.horizontal, Spacing.small)
            .padding(.vertical, Spacing.xSmall)
            .background(isSelected ? Palette.fill2 : .clear, in: RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(page.locale.name), \(note)"))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("restore.locale.\(page.locale.code)")
    }
}
