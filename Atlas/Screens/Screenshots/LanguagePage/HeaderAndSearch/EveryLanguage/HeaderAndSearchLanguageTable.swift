//
//  HeaderAndSearchLanguageTable.swift
//  Atlas
//

import SwiftUI

/// "In every language" (board 94): a card with a row per language, its
/// header and search results state, and Open; the language shown above is
/// highlighted and says so. Columns share the width, so the table fits 860
/// pt; each row reads in VoiceOver as one line, with Open beside it.
struct HeaderAndSearchLanguageTable: View {
    @Bindable var viewModel: ScreenshotsViewModel

    var body: some View {
        let rows = viewModel.storeArtworkLanguageRows
        VStack(alignment: .leading, spacing: 0) {
            heading
            Divider()
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                if index > 0 { Divider() }
                HeaderAndSearchLanguageRowView(row: row) { viewModel.openStoreArtworkLanguage(row.locale) }
            }
        }
        .background(Palette.raised, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Palette.separator)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Header and search results in every language", comment: "kind:label · VoiceOver, Header and Search"))
        .accessibilityIdentifier("screenshots.headerAndSearch.everyLanguage")
    }

    private var heading: some View {
        // The rows' columns: the same nesting, so they line up.
        HStack(spacing: Spacing.medium) {
            HStack(spacing: Spacing.medium) {
                Text("In every language", comment: "kind:section-title · Header and Search")
                    .atlasTextStyle(.headline)
                    .lineLimit(1)
                    .frame(minWidth: Metrics.headerAndSearchLanguageMinWidth, maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                Group {
                    Text("Header", comment: "kind:label · column, In every language")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text("Search results", comment: "kind:label · column, In every language")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
                .lineLimit(1)
                .accessibilityHidden(true)
            }
            Color.clear.frame(width: Metrics.headerAndSearchOpenColumnWidth, height: 0)
        }
        .padding(.horizontal, Spacing.medium)
        .padding(.top, Spacing.small)
        .padding(.bottom, Spacing.xSmall)
    }
}
