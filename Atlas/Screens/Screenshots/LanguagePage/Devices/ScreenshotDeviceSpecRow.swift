//
//  ScreenshotDeviceSpecRow.swift
//  Atlas
//

import SwiftUI

/// The device's line under the controls (board 94): its name in bold, the
/// size in pixels, "5 of 10", Required or Optional (red when required and
/// there are none), Sizes (a popover with the accepted sizes) and the
/// device's short note.
struct ScreenshotDeviceSpecRow: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let locale: StoreLocale

    @State private var showsSizes = false

    #if DEBUG
    /// The `sh94-dev-sizes` scenes open Sizes when the row shows.
    static var debugOpensSizes = false
    #endif

    var body: some View {
        let device = viewModel.viewState.device
        let spec = device.spec
        let count = viewModel.deviceCount(locale: locale.code, device: device)
        let countTitle = viewModel.deviceCountTitle(count)
        HStack(spacing: Spacing.xSmall) {
            HStack(spacing: Spacing.xSmall) {
                Text(spec.name)
                    .fontWeight(.semibold)
                Text(spec.mainSizeTitle)
                    .monospacedDigit()
                    .foregroundStyle(Palette.label2)
                Text(verbatim: "·")
                    .foregroundStyle(Palette.label2)
                Text(countTitle)
                    .monospacedDigit()
                    .foregroundStyle(Palette.label2)
                Pill(text: requirement(spec), style: spec.isRequired && count == 0 ? .danger : .outline)
            }
            .fixedSize()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(String(
                localized: "\(spec.name), \(spec.mainSize.title) pixels, \(countTitle), \(requirement(spec))",
                comment: "kind:a11y · the device's line"
            )))
            .accessibilityIdentifier("screenshots.page.spec.summary")
            Button {
                showsSizes = true
            } label: {
                Label(String(localized: "Sizes", comment: "kind:button · opens a device's accepted sizes"), systemImage: "info.circle")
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
            // The note shows whole or not at all (the prototype drops it
            // under 940 pt rather than cut it).
            ViewThatFits(in: .horizontal) {
                Text(spec.note)
                    .foregroundStyle(Palette.label2)
                    .lineLimit(1)
                    .fixedSize()
                Color.clear.frame(width: 0, height: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .help(spec.note)
        }
        .atlasTextStyle(.subheadline)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.page.spec")
        #if DEBUG
        .onAppear { if Self.debugOpensSizes { showsSizes = true } }
        #endif
    }

    private func requirement(_ spec: DeviceSpec) -> String {
        spec.isRequired
            ? String(localized: "Required", comment: "kind:status · a device App Review needs screenshots for")
            : String(localized: "Optional", comment: "kind:status · a device whose screenshots are optional")
    }
}
