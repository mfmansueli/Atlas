//
//  IdeaTableRow.swift
//  Atlas
//

import SwiftUI

/// A word or a phrase from Apple: what it is, its popularity, and what can
/// be done with it. One stop for VoiceOver, which says the three together
/// and does the row's action.
struct IdeaTableRow<Action: View>: View {
    let title: String
    var caption: String?
    var issue: String?
    let score: AppleAdsScore
    let speech: String
    /// The button's, for VoiceOver; nil when the row has none.
    var perform: (() -> Void)?
    @ViewBuilder var action: () -> Action

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(contrast == .increased ? Palette.separator2 : Palette.separator)
                .frame(height: 0.5)
            WordColumnsLayout(hasPopularity: true) {
                VStack(alignment: .leading, spacing: Metrics.wordNoteSpacing) {
                    Text(title)
                        .atlasTextStyle(.callout)
                        .fontWeight(.semibold)
                        .foregroundStyle(Palette.label)
                    if let caption {
                        Text(caption)
                            .atlasTextStyle(.subheadline)
                            .foregroundStyle(Palette.label2)
                    }
                    if let issue { InlineMessage.warning(issue) }
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                WordPopularityCell(score: score)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label)
                    .padding(.leading, Spacing.small)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                action()
                    .padding(.leading, Spacing.small)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .padding(.vertical, Metrics.wordRowPadding)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(speech))
        .accessibilityAddTraits(perform == nil ? [] : .isButton)
        .accessibilityAction { perform?() }
    }
}
