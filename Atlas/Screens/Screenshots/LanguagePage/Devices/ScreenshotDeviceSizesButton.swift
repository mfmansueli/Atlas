//
//  ScreenshotDeviceSizesButton.swift
//  Atlas
//

import SwiftUI

/// Sizes, on the device's line and on the set's (README-DS §17 and §30): a
/// popover with the sizes App Store Connect takes for the device in view. On
/// Apple Watch, whose size is one for the app, the sheet that changes it (§33).
struct ScreenshotDeviceSizesButton: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let locale: StoreLocale
    /// The ⓘ before the name; the set's line has the name alone.
    var showsSymbol = true

    @State private var showsSizes = false

    #if DEBUG
    /// The `sh94-dev-sizes` scenes open Sizes when the line shows.
    static var debugOpensSizes = false
    #endif

    var body: some View {
        let device = viewModel.viewState.device
        let spec = device.spec
        let title = String(localized: "Sizes", comment: "kind:button · opens a device's accepted sizes")
        Button {
            if viewModel.opensSizeSheet(device) { viewModel.handSheet = .watchSize } else { showsSizes = true }
        } label: {
            if showsSymbol {
                Label(title, systemImage: "info.circle")
            } else {
                Text(title)
            }
        }
        .plainButton()
        .fixedSize()
        .help(String(localized: "The sizes \(spec.name) takes", comment: "kind:tooltip"))
        .accessibilityLabel(Text(String(localized: "Sizes for \(spec.name)", comment: "kind:a11y")))
        .accessibilityIdentifier("screenshots.page.spec.sizes")
        .popover(isPresented: $showsSizes, arrowEdge: .bottom) {
            ScreenshotDeviceSizesPopover(
                spec: spec,
                rows: viewModel.deviceSizeRows(device, locale: locale.code),
                footer: spec.footer(appName: viewModel.app.name)
            )
        }
        #if DEBUG
        .onAppear { if Self.debugOpensSizes { showsSizes = true } }
        #endif
    }
}
