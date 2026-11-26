//
//  ScreenshotDeviceEmptyBanner.swift
//  Atlas
//

import SwiftUI

/// A device without screenshots here nor in the primary language (board
/// 94): amber when App Review needs them, neutral when they're optional,
/// with Add Files… and Make Screenshots….
struct ScreenshotDeviceEmptyBanner: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let notice: ScreenshotDeviceEmptyNotice

    var body: some View {
        Banner(kind: notice.kind, title: notice.title, message: notice.message, isInline: notice.message != nil) {
            Button(String(localized: "Add Files…", comment: "kind:button · opens Add Screenshots")) {
                viewModel.handSheet = .add([])
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("screenshots.devices.empty.add")
            ScreenshotsMakeButton(viewModel: viewModel, showsName: true, identifier: "screenshots.makeScreenshots")
        }
        // The banner sits in the page's column, not at its edge.
        .padding(.horizontal, -Spacing.large)
        .padding(.vertical, -Spacing.small)
        .accessibilityIdentifier("screenshots.devices.empty")
    }
}
