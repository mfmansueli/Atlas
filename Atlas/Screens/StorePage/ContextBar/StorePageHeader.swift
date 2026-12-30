//
//  StorePageHeader.swift
//  Atlas
//

import SwiftUI

/// The top of the Store Page: the two versions as tabs, the platform for an
/// app on several, and Editor or In-App Texts. In-App Texts isn't part of a
/// version, so there the tabs make way for a line about what it is. Asking
/// the assistant is the toolbar's Suggest Texts… (board 57); the request's
/// host stays at the trailing edge.
struct StorePageHeader: View {
    @Bindable var viewModel: StorePageViewModel

    /// Editor and In-App Texts; Coverage is in the ⋯ menu and, while it
    /// shows, neither segment is selected.
    private static let modes: [StorePageMode] = [.editor, .inAppTexts]

    var body: some View {
        row
            .frame(minHeight: Metrics.storePageHeaderMinHeight)
            .fixedSize(horizontal: false, vertical: true)
            .overlay(alignment: .topTrailing) { StorePageAskHost(viewModel: viewModel) }
    }

    @ViewBuilder
    private var row: some View {
        if viewModel.mode == .inAppTexts {
            WrappingRow(spacing: Spacing.medium) {
                Text("In-App Purchase names and descriptions, in every language.", comment: "kind:description · Store Page, over In-App Texts")
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .growsInRow(minWidth: Metrics.versionBarTextMinWidth)
                controls
                    .growsInRow(alignment: .trailing)
            }
        } else {
            // The smallest window is a few points short of the tabs' full
            // width; longer words than that put the views on their own line.
            ViewThatFits(in: .horizontal) {
                line(isCompact: false)
                line(isCompact: true)
                WrappingRow(spacing: Spacing.medium) {
                    tabs(isCompact: true)
                    controls
                        .growsInRow(alignment: .trailing)
                }
            }
        }
    }

    private func line(isCompact: Bool) -> some View {
        HStack(spacing: 0) {
            tabs(isCompact: isCompact)
            Spacer(minLength: Spacing.medium)
            controls
        }
    }

    @ViewBuilder
    private func tabs(isCompact: Bool) -> some View {
        if let context = viewModel.context {
            if context.showsTabs {
                VersionTabs(
                    items: VersionTabItem.items(for: context, changes: viewModel.nextChangeCount, suggestions: viewModel.totalSuggestionCount),
                    selection: $viewModel.tab, isCompact: isCompact
                )
            }
        } else if viewModel.errorMessage == nil {
            StorePageTabsSkeleton(isCompact: isCompact)
        }
    }

    private var controls: some View {
        HStack(spacing: Spacing.medium) {
            if let platform = viewModel.pages?.platform, viewModel.newVersionPlatforms.count > 1, viewModel.mode != .inAppTexts {
                StorePagePlatformMenu(viewModel: viewModel, platform: platform)
            }
            FittingSegmentedPicker(
                label: String(localized: "Store Page views"),
                options: Self.modes.map { ($0, $0.title) },
                selection: $viewModel.mode
            )
            .fixedSize()
            .accessibilityIdentifier("storePage.modePicker")
            if viewModel.isLoaded, viewModel.mode == .inAppTexts {
                StorePageMoreMenu(viewModel: viewModel)
            }
        }
        .fixedSize()
    }
}
