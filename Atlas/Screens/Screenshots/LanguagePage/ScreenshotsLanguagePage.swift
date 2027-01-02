//
//  ScreenshotsLanguagePage.swift
//  Atlas
//

import SwiftUI

/// Screenshots, one language at a time (board 93A, README-DS §17): the top
/// (the section's sentence and Accept), the version's bar while Apple has it
/// (README-DS §20; not on Header and Search), the language strip with All
/// Languages, one row of controls (Screenshots · Header and Search, the
/// device menu, Make…, Preview, Manage), then the device's screenshots, or
/// the language's header and search artwork (board 94). All Languages lists
/// every language instead. Preview opens the App Store page in a sheet.
///
/// An app without an iPhone or iPad version (README-DS §30) has no Header and
/// Search and no other device: the set's line takes the controls' place and
/// the device's line.
struct ScreenshotsLanguagePage: View {
    @Bindable var viewModel: ScreenshotsViewModel

    /// The page is under 760 pt: icons on the set's line, and smaller Mac
    /// and Apple Vision Pro screenshots.
    @State private var isCompact = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                ScreenshotsTopBar(viewModel: viewModel)
                versionBar
                ScreenshotsLanguageStrip(viewModel: viewModel)
                if viewModel.hasHeaderAndSearch {
                    ScreenshotsControlRow(viewModel: viewModel, locale: locale)
                } else {
                    ScreenshotSetLine(viewModel: viewModel, locale: locale, isCompact: isCompact)
                }
                content
            }
            .padding(.horizontal, Spacing.xLarge)
            .padding(.vertical, Spacing.large)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        // The width the window offers, not the page's own (a page measured
        // after the fact kept measuring wide and pushed the sidebar off).
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .topLeading)
        .onGeometryChange(for: Bool.self) { geometry in
            geometry.size.width < Metrics.screenshotSetLineNamesMinWidth
        } action: { compact in
            isCompact = compact
        }
        // Ends above the Autopilot bar.
        .leavesChatRoom()
        .accessibilityIdentifier("screenshots.page")
        // Every tab and the Preview show each language's live header and
        // search artwork; read once per version (memoised).
        .task(id: viewModel.liveArtworkKey) {
            if viewModel.hasHeaderAndSearch { await viewModel.loadLiveArtwork() }
        }
        .sheet(item: $viewModel.handSheet) { sheet in
            ScreenshotHandSheetView(viewModel: viewModel, sheet: sheet, locale: locale)
        }
        .sheet(isPresented: $viewModel.viewState.isPreviewPresented) {
            ScreenshotsPreviewSheet(viewModel: viewModel, locale: locale)
        }
    }

    private var locale: StoreLocale { viewModel.currentPageLocale }

    /// Shown while the device in view's screenshots can't change. Header and
    /// search artwork doesn't go with the version.
    @ViewBuilder
    private var versionBar: some View {
        if viewModel.pageKind == .screenshots, let context = viewModel.versionContext, !context.canEditScreenshots {
            SentVersionBar(
                app: viewModel.app, context: context, page: .screenshots,
                waiting: viewModel.waitingSuggestionCount, shots: viewModel.waitingShotCount
            )
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.pageKind {
        case .headerAndSearch:
            HeaderAndSearchTab(viewModel: viewModel, locale: locale)
        case .screenshots:
            if viewModel.pageShowsAll {
                ScreenshotsLanguageList(viewModel: viewModel)
            } else {
                if viewModel.hasHeaderAndSearch { ScreenshotDeviceSpecRow(viewModel: viewModel, locale: locale) }
                ScreenshotsShotsTab(viewModel: viewModel, locale: locale, isCompact: isCompact)
            }
        }
    }
}
