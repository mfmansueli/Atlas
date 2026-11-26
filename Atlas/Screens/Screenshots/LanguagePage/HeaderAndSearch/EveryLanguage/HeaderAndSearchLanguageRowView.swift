//
//  HeaderAndSearchLanguageRowView.swift
//  Atlas
//

import SwiftUI

/// One language in "In every language": flag and name, its header's and
/// search results' state (accent while not pushed, red when it's to be
/// deleted, grey for none), and Open, or "Shown above" on the language at
/// the top, whose row is tinted.
struct HeaderAndSearchLanguageRowView: View {
    let row: StoreArtworkLanguageRow
    let onOpen: () -> Void

    var body: some View {
        HStack(spacing: Spacing.medium) {
            HStack(spacing: Spacing.medium) {
                HStack(spacing: Spacing.small) {
                    FlagTile(regionCode: row.locale.regionCode)
                    Text(row.locale.name)
                        .atlasTextStyle(.callout)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
                .frame(minWidth: Metrics.headerAndSearchLanguageMinWidth, maxWidth: .infinity, alignment: .leading)
                state(row.headerTitle, row.header)
                state(row.searchTitle, row.search)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(row.accessibilityLabel))
            .accessibilityIdentifier("screenshots.headerAndSearch.row.\(row.id).state")
            action
                .frame(width: Metrics.headerAndSearchOpenColumnWidth, alignment: .trailing)
        }
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.xSmall)
        .frame(minHeight: Metrics.tableRowHeight)
        .background(row.isOpen ? Palette.accentTint : .clear)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.headerAndSearch.row.\(row.id)")
    }

    private func state(_ title: String, _ state: StoreArtworkState) -> some View {
        Text(title)
            .atlasTextStyle(.subheadline)
            .foregroundStyle(color(state))
            .lineLimit(2)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var action: some View {
        if row.isOpen {
            Text("Shown above", comment: "kind:status · Header and Search, In every language")
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
                .lineLimit(1)
                .accessibilityHidden(true)
        } else {
            Button(String(localized: "Open", comment: "kind:button · Header and Search, In every language"), action: onOpen)
                .rowActionButton()
                .fixedSize()
                .help(String(localized: "Shows \(row.locale.name)’s header and search results artwork above.", comment: "kind:tooltip"))
                .accessibilityLabel(Text("Open \(row.locale.name)", comment: "kind:label · VoiceOver, In every language"))
                .accessibilityIdentifier("screenshots.headerAndSearch.row.\(row.id).open")
        }
    }

    /// Accent for what's not pushed, red for a deletion, grey for none.
    private func color(_ state: StoreArtworkState) -> Color {
        switch state {
        case .new, .replaced: Palette.accentText
        case .willBeDeleted: Palette.err
        case .none: Palette.label2
        case .live: Palette.label
        }
    }
}
