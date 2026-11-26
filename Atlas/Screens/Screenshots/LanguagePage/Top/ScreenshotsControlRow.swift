//
//  ScreenshotsControlRow.swift
//  Atlas
//

import SwiftUI

/// One row above the content (board 93A), in this order: Screenshots ·
/// Header and Search (segmented), the device menu, space, Make
/// Screenshots… (AI; Make Artwork… on Header and Search), Preview (eye) and
/// Manage ▾ (not on Header and Search). Under 940 pt Make… and Preview show
/// their icon only, with the name in VoiceOver and the tooltip.
///
/// Agent 1 owns this file. Phase 0 stub.
struct ScreenshotsControlRow: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let locale: StoreLocale

    var body: some View {
        HStack(spacing: Spacing.small) {
            Picker("Show", selection: $viewModel.viewState.kind) {
                ForEach(ScreenshotsKind.allCases) { kind in
                    Text(kind.title).tag(kind)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
            .accessibilityIdentifier("screenshots.page.kind")
            if viewModel.viewState.kind == .screenshots {
                ScreenshotDeviceMenu(viewModel: viewModel, locale: locale)
            }
            Spacer(minLength: Spacing.small)
            Button("Preview", systemImage: "eye") { viewModel.viewState.isPreviewPresented = true }
                .accessibilityIdentifier("screenshots.page.preview")
            if viewModel.viewState.kind == .screenshots {
                ScreenshotHandManageMenu(viewModel: viewModel, locale: locale)
            }
        }
    }
}
