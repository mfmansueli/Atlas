//
//  WordAddChip.swift
//  Atlas
//

import SwiftUI

/// "Add a Word…" after the chips: an outlined link chip.
struct WordAddChip: View {
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            Text("Add a Word…", comment: "kind:button · Check Words, opens Try a word")
                .atlasTextStyle(.callout)
                .foregroundStyle(isEnabled ? Palette.accentText : Palette.label3)
                .lineLimit(1)
                .padding(.horizontal, Metrics.wordChipPadding)
                .frame(height: Metrics.wordChipHeight)
                .overlay(Capsule().strokeBorder(Palette.separator2, lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("words.add")
    }
}
