//
//  PromotedNote.swift
//  Atlas
//

import SwiftUI

/// A note above the promoted purchases: what's in the way, or a question,
/// with its buttons beside the text, or under it when there's no room.
struct PromotedNote<Actions: View>: View {
    let title: String
    let text: String
    /// Amber: the person is needed. Neutral otherwise.
    let isWarning: Bool
    @ViewBuilder let actions: () -> Actions

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: Spacing.large) {
                texts.frame(minWidth: Metrics.promotedPreviewWidth, maxWidth: .infinity, alignment: .leading)
                HStack(spacing: Spacing.small, content: actions).fixedSize()
            }
            VStack(alignment: .leading, spacing: Spacing.medium) {
                texts.frame(maxWidth: .infinity, alignment: .leading)
                FlowLayout { actions() }
            }
        }
        .padding(Spacing.large)
        .background(isWarning ? Palette.warnTint : Palette.fill1, in: shape)
        .overlay { if contrast == .increased { shape.strokeBorder(Palette.separator2, lineWidth: 1) } }
        .accessibilityElement(children: .contain)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: Spacing.tiny) {
            Text(title)
                .atlasTextStyle(.headline)
                .accessibilityAddTraits(.isHeader)
            Text(text)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
