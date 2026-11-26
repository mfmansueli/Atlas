//
//  ScreenshotsPreviewSheet.swift
//  Atlas
//

import SwiftUI

/// Preview's sheet (board 93A): "On the App Store", the language and
/// device, Now · Suggested, and the App Store page as people see it. Read
/// only; Done, Esc or Space close it.
///
/// Agent 4 owns this file. Phase 0 stub.
struct ScreenshotsPreviewSheet: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let locale: StoreLocale

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            StoreArtworkPreviewAside(viewModel: viewModel, locale: locale)
            Button("Done") { dismiss() }
                .keyboardShortcut(.defaultAction)
                .padding(Spacing.medium)
        }
        .accessibilityIdentifier("screenshots.preview")
    }
}
