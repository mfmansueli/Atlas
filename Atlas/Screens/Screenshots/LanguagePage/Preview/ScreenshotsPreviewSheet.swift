//
//  ScreenshotsPreviewSheet.swift
//  Atlas
//

import SwiftUI

/// What the Preview button opens: the App Store page of the app's own
/// device. An app with an iPhone or iPad version keeps the iPhone page
/// (README-DS §17); one only for Apple Watch, the Mac or Apple Vision Pro
/// gets that device's (README-DS §31).
struct ScreenshotsPreviewSheet: View {
    let viewModel: ScreenshotsViewModel
    let locale: StoreLocale

    #if DEBUG
    /// What the `wv-*` scenes open the device's page on.
    static var debugSide = DevicePreviewSide.after
    static var debugIsLarger = false
    #endif

    var body: some View {
        if let platform = viewModel.devicePagePlatform {
            #if DEBUG
            DevicePreviewSheet(viewModel: viewModel, locale: locale, platform: platform, side: Self.debugSide, isLarger: Self.debugIsLarger)
            #else
            DevicePreviewSheet(viewModel: viewModel, locale: locale, platform: platform)
            #endif
        } else {
            PhonePreviewSheet(viewModel: viewModel, locale: locale)
        }
    }
}
