//
//  QuietNote.swift
//  Atlas
//

import SwiftUI

/// A short fact under a card, on fill 1 (board 113): "That's the only
/// thing it needs", "What it doesn't do". Not a warning and not a button.
struct QuietNote: View {
    let title: String
    let message: String

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
        VStack(alignment: .leading, spacing: Spacing.tiny) {
            Text(title)
                .atlasTextStyle(.headline)
            Text(message)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.large)
        .padding(.vertical, Spacing.medium)
        .background(Palette.fill1, in: shape)
        .overlay {
            if contrast == .increased { shape.strokeBorder(Palette.separator2, lineWidth: 1) }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    QuietNote(title: "That’s the only thing it needs", message: "Your own key has no Issuer ID.")
        .padding()
        .frame(width: 660)
}
