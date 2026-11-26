//
//  HeaderAndSearchTab.swift
//  Atlas
//

import SwiftUI

/// Header and Search (board 94): the open language's header (21:9) and
/// search results artwork (3:2) large, with their state and Edit ▾ / Add ▾;
/// the note with Copy to Other Languages…; and "In every language", each
/// language's header and search state with Open.
///
/// Agent 3 owns this file. Phase 0 stub: board 78's tiles.
struct HeaderAndSearchTab: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let locale: StoreLocale

    var body: some View {
        StoreArtworkSection(viewModel: viewModel, locale: locale)
    }
}
