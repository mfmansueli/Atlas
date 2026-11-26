//
//  ScreenshotDeviceMenu.swift
//  Atlas
//

import SwiftUI

/// The device menu (board 94), in place of the iPhone · iPad · Mac
/// segments: only the devices the app runs on, in three groups (iPhone,
/// iPad and Mac, Other devices), each with its size and how many it has.
///
/// Agent 2 owns this file. Phase 0 stub: the old segments.
struct ScreenshotDeviceMenu: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let locale: StoreLocale

    var body: some View {
        if viewModel.pageDisplays.count > 1 {
            Picker("Device", selection: $viewModel.displayType) {
                ForEach(viewModel.pageDisplays, id: \.self) { display in
                    Text(display.title).tag(display)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
            .accessibilityIdentifier("screenshots.page.device")
        }
    }
}
