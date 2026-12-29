//
//  HeaderAndSearchTab.swift
//  Atlas
//

import SwiftUI

/// Header and Search (board 94, README-DS §17): the open language's header
/// (21:9) and search results artwork (3:2) large, with their exact size,
/// state and Edit ▾ / Add ▾; the note with Copy to Other Languages… (or
/// Copy from English (U.S.)…); and "In every language", each language's
/// header and search state with Open. All Languages shows only "In every
/// language".
struct HeaderAndSearchTab: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let locale: StoreLocale

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            if !viewModel.pageShowsAll {
                FlowLayout(alignment: .top, spacing: Spacing.medium, lineSpacing: Spacing.medium) {
                    ForEach(StoreArtworkPlace.allCases, id: \.self) { place in
                        StoreArtworkTileView(
                            viewModel: viewModel, slot: viewModel.storeArtworkSlot(place, locale: locale.code), localeName: locale.name, size: .large
                        )
                    }
                }
                .environment(\.layoutDirection, locale.isRTL ? .rightToLeft : .leftToRight)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("screenshots.artwork")
                HeaderAndSearchNoteRow(viewModel: viewModel, locale: locale)
            }
            HeaderAndSearchLanguageTable(viewModel: viewModel)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .task(id: viewModel.liveArtworkKey) { await viewModel.loadLiveArtwork() }
        .sheet(item: $viewModel.artworkCopy) { draft in
            StoreArtworkCopySheet(viewModel: viewModel, draft: draft)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.headerAndSearch")
    }
}
