//
//  WordTableRow.swift
//  Atlas
//

import SwiftUI

/// One word in the table: its popularity, and what was counted in the apps
/// Apple shows for it. The chosen one is in the accent's tint.
struct WordTableRow: View {
    let row: WordRow
    let hasPopularity: Bool
    let isSelected: Bool
    let action: () -> Void

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        Button(action: action) {
            WordColumnsLayout(hasPopularity: hasPopularity) {
                Text(row.word)
                    .fontWeight(.semibold)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if hasPopularity {
                    number(WordPopularityCell(score: row.score))
                }
                number(WordCountCell(reading: row.reading, count: \.withManyRatings, saysWhy: true))
                number(WordCountCell(reading: row.reading, count: \.withWordInName))
            }
            .atlasTextStyle(.callout)
            .foregroundStyle(Palette.label)
            .padding(.vertical, Metrics.wordRowPadding)
            .contentShape(Rectangle())
            .background {
                if isSelected {
                    shape.fill(Palette.accentTint)
                        .overlay {
                            if contrast == .increased { shape.strokeBorder(Palette.accent, lineWidth: 1) }
                        }
                        .padding(.horizontal, -Spacing.small)
                }
            }
        }
        .buttonStyle(.plain)
        .focusable(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(row.word))
        .accessibilityValue(Text(WordRowSpeech.text(for: row, hasPopularity: hasPopularity)))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction { action() }
        .accessibilityIdentifier("words.row.\(row.id)")
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.field, style: .continuous)
    }

    private func number(_ cell: some View) -> some View {
        cell
            .multilineTextAlignment(.trailing)
            .padding(.leading, Spacing.small)
            .frame(maxWidth: .infinity, alignment: .trailing)
    }
}
