//
//  HeaderAndSearchNoteRow.swift
//  Atlas
//

import SwiftUI

/// Under the large tiles: each language's artwork is its own and reviewed
/// on its own, and Copy to Other Languages… (or Copy from English
/// (U.S.)… when the open language has none) at the right.
struct HeaderAndSearchNoteRow: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let locale: StoreLocale

    var body: some View {
        HStack(alignment: .center, spacing: Spacing.medium) {
            Text(
                """
                Each language has its own header and search results artwork. \
                They’re reviewed on their own: once approved, a change can go live without a new version.
                """,
                comment: "kind:label · Header and Search"
            )
            .atlasTextStyle(.subheadline)
            .foregroundStyle(Palette.label2)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier("screenshots.headerAndSearch.note")
            if let title = viewModel.storeArtworkCopyTitle(for: locale) {
                Button(title) { viewModel.openStoreArtworkCopy(for: locale) }
                    .secondaryButton()
                    .fixedSize()
                    .help(String(localized: "Each language you choose gets its own copy, in Review & Push.", comment: "kind:tooltip · Header and Search"))
                    .accessibilityIdentifier("screenshots.headerAndSearch.copy")
            }
        }
    }
}
