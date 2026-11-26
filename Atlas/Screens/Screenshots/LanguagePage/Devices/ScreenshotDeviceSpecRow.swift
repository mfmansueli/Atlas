//
//  ScreenshotDeviceSpecRow.swift
//  Atlas
//

import SwiftUI

/// The device's line under the controls (board 94): its name in bold, the
/// size in pixels, "5 of 10", Required or Optional, Sizes (a popover with
/// the accepted sizes) and the device's short note.
///
/// Agent 2 owns this file. Phase 0 stub.
struct ScreenshotDeviceSpecRow: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let locale: StoreLocale

    var body: some View {
        let spec = viewModel.viewState.device.spec
        HStack(spacing: Spacing.small) {
            Text(spec.name).fontWeight(.semibold)
            Text(spec.mainSizeTitle).foregroundStyle(Palette.label2)
        }
        .atlasTextStyle(.subheadline)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("screenshots.page.spec")
    }
}
