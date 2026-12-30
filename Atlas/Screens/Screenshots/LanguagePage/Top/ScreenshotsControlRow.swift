//
//  ScreenshotsControlRow.swift
//  Atlas
//

import SwiftUI

/// One row above the content (board 93A), in this order: Screenshots ·
/// Header and Search (segmented), the device menu, space, Make
/// Screenshots… (AI; Make Artwork… on Header and Search), Preview (eye),
/// Manage ▾ (not on Header and Search, nor on All Languages) and More (the
/// Sets, Template, Captions and Captures views). Under 940 pt of page width,
/// Make… and Preview show their icon only, with the name in VoiceOver and
/// the tooltip. Wider, when a long device name (Apple Vision Pro, iPhone
/// Duo · outer display) leaves no room for both names, Preview folds first,
/// so the AI button keeps its name. When even the icons don't fit (860 pt
/// with a long device name), the buttons take a second line. While Apple
/// has the version, only Preview stays.
struct ScreenshotsControlRow: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let locale: StoreLocale

    /// The page is 940 pt or wider: Make… and Preview may show their names.
    @State private var isWide = true

    var body: some View {
        Group {
            if isWide {
                ViewThatFits(in: .horizontal) {
                    row(showsMakeName: true, showsPreviewName: true)
                    row(showsMakeName: true, showsPreviewName: false)
                    row(showsMakeName: false, showsPreviewName: false)
                    twoLines
                }
            } else {
                ViewThatFits(in: .horizontal) {
                    row(showsMakeName: false, showsPreviewName: false)
                    twoLines
                }
            }
        }
        // The width the page offers, not the row's own, so the names never
        // make the page wider than the window.
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        .onGeometryChange(for: Bool.self) { geometry in
            // The page's margins are outside the row.
            geometry.size.width + 2 * Spacing.xLarge >= Metrics.screenshotsRowLabelsMinWidth
        } action: { wide in
            isWide = wide
        }
        .pageControlSize()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.row")
    }

    private var kind: ScreenshotsKind { viewModel.viewState.kind }

    private func row(showsMakeName: Bool, showsPreviewName: Bool) -> some View {
        HStack(spacing: Spacing.small) {
            kindAndDevice
            Spacer(minLength: Spacing.small)
            actions(showsMakeName: showsMakeName, showsPreviewName: showsPreviewName)
        }
    }

    /// The smallest windows (860 pt with a long device name): the buttons go
    /// under the picker and the device menu, so Manage ▾ and More aren't cut
    /// at the page's edge.
    private var twoLines: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack(spacing: Spacing.small) {
                kindAndDevice
            }
            HStack(spacing: Spacing.small) {
                actions(showsMakeName: false, showsPreviewName: false)
            }
        }
    }

    @ViewBuilder
    private var kindAndDevice: some View {
        let label = String(localized: "Show", comment: "kind:label · Screenshots' segmented control, Screenshots or Header and Search")
        Picker(label, selection: $viewModel.viewState.kind) {
            ForEach(ScreenshotsKind.allCases) { kind in
                Text(kind.title).tag(kind)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .fixedSize()
        .accessibilityIdentifier("screenshots.page.kind")
        if kind == .screenshots {
            ScreenshotDeviceMenu(viewModel: viewModel, locale: locale)
        }
    }

    @ViewBuilder
    private func actions(showsMakeName: Bool, showsPreviewName: Bool) -> some View {
        // While Apple has the version its screenshots are to look at; header
        // and search artwork can still change.
        let canEdit = kind == .headerAndSearch || viewModel.canEditShots
        if canEdit { ScreenshotsMakeButton(viewModel: viewModel, showsName: showsMakeName) }
        ScreenshotsPreviewButton(viewModel: viewModel, showsName: showsPreviewName || !canEdit)
        if canEdit {
            if kind == .screenshots, !viewModel.pageShowsAll {
                ScreenshotHandManageMenu(viewModel: viewModel, locale: locale)
            }
            ScreenshotsMoreMenu(viewModel: viewModel)
        }
    }
}
