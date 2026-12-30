//
//  WordsTableCard.swift
//  Atlas
//

import SwiftUI

/// "Your words in the United States": every word with what was counted, and
/// Change Country…. One stop for the keyboard, where ↑ and ↓ choose a word.
struct WordsTableCard: View {
    let viewModel: WordsViewModel
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        Card {
            WrappingRow(spacing: Spacing.medium) {
                VStack(alignment: .leading, spacing: Metrics.wordNoteSpacing) {
                    Text("Your words in \(StoreCountryName.phrase(viewModel.country))", comment: "kind:title · Check Words, over the table; the country, e.g. the United States")
                        .atlasTextStyle(.title3)
                        .foregroundStyle(Palette.label)
                        .accessibilityAddTraits(.isHeader)
                    Text(viewModel.tableText())
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .accessibilityIdentifier("words.table.text")
                }
                .fixedSize(horizontal: false, vertical: true)
                .growsInRow(minWidth: Metrics.versionBarTextMinWidth)
                Button {
                    viewModel.sheet = .country
                } label: {
                    Text("Change Country…", comment: "kind:button · Check Words, the same words in another country")
                }
                .secondaryButton()
                .fixedSize()
                .accessibilityIdentifier("words.changeCountry")
            }
            if viewModel.words.isEmpty {
                Text("No words yet. Add one to see which apps Apple shows for it.", comment: "kind:empty-state · Check Words, the keywords are empty")
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, Spacing.small)
                    .accessibilityIdentifier("words.empty")
            } else {
                table
            }
            footer
        }
        .accessibilityIdentifier("words.table.card")
    }

    private var table: some View {
        let selected = viewModel.selectedRow
        let hasPopularity = viewModel.hasPopularity
        return VStack(spacing: 0) {
            WordTableHeader(hasPopularity: hasPopularity)
            ForEach(viewModel.rows) { row in
                Rectangle()
                    .fill(contrast == .increased ? Palette.separator2 : Palette.separator)
                    .frame(height: 0.5)
                WordTableRow(row: row, hasPopularity: hasPopularity, isSelected: row.id == selected) { viewModel.pick(row.word) }
            }
        }
        .contentShape(.focusEffect, RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
        .focusable(interactions: .activate)
        .onMoveCommand { direction in
            switch direction {
            case .up: viewModel.pickRow(by: -1)
            case .down: viewModel.pickRow(by: 1)
            default: break
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Keywords in \(StoreCountryName.phrase(viewModel.country))", comment: "kind:accessibility-label · Check Words, the table"))
        .accessibilityIdentifier("words.table")
    }

    @ViewBuilder
    private var footer: some View {
        if viewModel.failedCount > 0 {
            WrappingRow(spacing: Spacing.small) {
                Text(
                    viewModel.failedCount == 1
                        ? String(localized: "Apple’s search didn’t answer for 1 word.", comment: "kind:error · Check Words, under the table")
                        : String(localized: "Apple’s search didn’t answer for \(viewModel.failedCount) words.", comment: "kind:error · Check Words, under the table")
                )
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.warn)
                Button("Try Again", action: viewModel.tryAgain)
                    .plainButton()
                    .atlasTextStyle(.callout)
                    .accessibilityIdentifier("words.tryAgain")
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("words.failed")
        }
        if let note = viewModel.countries.note(for: viewModel.country) {
            Text(note)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("words.countryNote")
        }
    }
}
