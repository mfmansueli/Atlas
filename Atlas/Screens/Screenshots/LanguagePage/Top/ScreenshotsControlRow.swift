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
/// or when the names don't fit, Make… and Preview show their icon only, with
/// the name in VoiceOver and the tooltip.
struct ScreenshotsControlRow: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let locale: StoreLocale

    /// The page is 940 pt or wider: Make… and Preview may show their names.
    @State private var isWide = true

    var body: some View {
        Group {
            if isWide {
                ViewThatFits(in: .horizontal) {
                    row(showsNames: true)
                    row(showsNames: false)
                }
            } else {
                row(showsNames: false)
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

    private func row(showsNames: Bool) -> some View {
        HStack(spacing: Spacing.small) {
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
            Spacer(minLength: Spacing.small)
            ScreenshotsMakeButton(viewModel: viewModel, showsName: showsNames)
            ScreenshotsPreviewButton(viewModel: viewModel, showsName: showsNames)
            if kind == .screenshots, !viewModel.pageShowsAll {
                ScreenshotHandManageMenu(viewModel: viewModel, locale: locale)
            }
            ScreenshotsMoreMenu(viewModel: viewModel)
        }
    }
}
