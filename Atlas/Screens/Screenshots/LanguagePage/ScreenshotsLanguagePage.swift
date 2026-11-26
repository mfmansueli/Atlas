//
//  ScreenshotsLanguagePage.swift
//  Atlas
//

import SwiftUI

/// Screenshots, one language at a time (board 93A, README-DS §17): the top
/// (the section's sentence and Accept), the language strip with All
/// Languages, one row of controls (Screenshots · Header and Search, the
/// device menu, Make…, Preview, Manage), then the device's screenshots, or
/// the language's header and search artwork (board 94). All Languages lists
/// every language instead. Preview opens the App Store page in a sheet.
struct ScreenshotsLanguagePage: View {
    @Bindable var viewModel: ScreenshotsViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                ScreenshotsTopBar(viewModel: viewModel)
                ScreenshotsLanguageStrip(viewModel: viewModel)
                ScreenshotsControlRow(viewModel: viewModel, locale: locale)
                content
            }
            .padding(.horizontal, Spacing.xLarge)
            .padding(.vertical, Spacing.large)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        // The width the window offers, not the page's own (a page measured
        // after the fact kept measuring wide and pushed the sidebar off).
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .topLeading)
        // Ends above the Autopilot bar.
        .leavesChatRoom()
        .accessibilityIdentifier("screenshots.page")
        // Every tab and the Preview show each language's live header and
        // search artwork; read once per version (memoised).
        .task(id: viewModel.liveArtworkKey) { await viewModel.loadLiveArtwork() }
        .sheet(item: $viewModel.handSheet) { sheet in
            ScreenshotHandSheetView(viewModel: viewModel, sheet: sheet, locale: locale)
        }
        .sheet(isPresented: $viewModel.viewState.isPreviewPresented) {
            ScreenshotsPreviewSheet(viewModel: viewModel, locale: locale)
        }
    }

    private var locale: StoreLocale { viewModel.currentPageLocale }

    @ViewBuilder
    private var content: some View {
        switch viewModel.viewState.kind {
        case .headerAndSearch:
            HeaderAndSearchTab(viewModel: viewModel, locale: locale)
        case .screenshots:
            if viewModel.pageShowsAll {
                ScreenshotsLanguageList(viewModel: viewModel)
            } else {
                ScreenshotDeviceSpecRow(viewModel: viewModel, locale: locale)
                ScreenshotsShotsTab(viewModel: viewModel, locale: locale)
            }
        }
    }
}
