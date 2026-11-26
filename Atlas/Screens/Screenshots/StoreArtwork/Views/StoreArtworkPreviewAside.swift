//
//  StoreArtworkPreviewAside.swift
//  Atlas
//

import SwiftUI

/// Beside a language's Screenshots page, as beside Store Page: its App
/// Store page with the header at the top and the "In search results" card
/// (`ScreenshotsStorePageMock`, as in Preview's sheet), and the Now ·
/// Suggested switch: Suggested adds the suggested captions and the changes
/// waiting in Review & Push. Board 93A moved the page into Preview's
/// sheet; this column stays for narrower uses of the same page.
struct StoreArtworkPreviewAside: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let locale: StoreLocale

    var body: some View {
        // One scroll view from the top of the page, so the toolbar's hard
        // edge spans this column too; the title and switch stay pinned.
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Spacing.small, pinnedViews: .sectionHeaders) {
                Section {
                    page
                        .padding(Spacing.tiny)
                        .padding(.bottom, Spacing.large)
                } header: {
                    header
                }
            }
        }
        .contentMargins(.top, Spacing.large, for: .scrollContent)
        // The page's trailing margin inside the scroll view, so the
        // toolbar's edge reaches the window's right edge.
        .contentMargins(.trailing, Spacing.xLarge, for: .scrollContent)
        .scrollIndicators(.never)
        .frame(width: Metrics.storePreviewColumnWidth + Spacing.xLarge)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.page.storePreview")
    }

    private var header: some View {
        HStack(spacing: Spacing.small) {
            Text("On the App Store", comment: "kind:section-title")
                .atlasTextStyle(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            Picker(String(localized: "Captions", comment: "kind:label"), selection: $viewModel.showsSuggestedCaptions) {
                Text("Now", comment: "kind:segment").tag(false)
                Text("Suggested", comment: "kind:segment").tag(true)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .controlSize(.small)
            .fixedSize()
            .accessibilityIdentifier("screenshots.page.mode")
        }
        .padding(.bottom, Spacing.small)
        .background(Palette.content)
    }

    /// The same page as Preview's sheet, shorter.
    private var page: some View {
        ScreenshotsStorePageMock(viewModel: viewModel, locale: locale, showsSuggested: viewModel.showsSuggestedCaptions, isCompact: true)
    }
}
