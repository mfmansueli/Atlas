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

    var body: some View {
        let device = viewModel.viewState.device
        let spec = device.spec
        let count = viewModel.deviceCount(locale: locale.code, device: device)
        let countTitle = viewModel.deviceCountTitle(count)
        let size = viewModel.deviceSize(device, locale: locale.code)
        HStack(spacing: Spacing.xSmall) {
            HStack(spacing: Spacing.xSmall) {
                Text(spec.name)
                    .fontWeight(.semibold)
                Text(DeviceSpec.pixelsTitle(size))
                    .monospacedDigit()
                    .foregroundStyle(Palette.label2)
                Text(verbatim: "·")
                    .foregroundStyle(Palette.label2)
                Text(countTitle)
                    .monospacedDigit()
                    .foregroundStyle(Palette.label2)
                Pill(text: spec.requirementTitle, style: spec.isRequired && count == 0 ? .danger : .outline)
            }
            .fixedSize()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(String(
                localized: "\(spec.name), \(size.title) pixels, \(countTitle), \(spec.requirementTitle)",
                comment: "kind:a11y · the device's line"
            )))
            .accessibilityIdentifier("screenshots.page.spec.summary")
            ScreenshotDeviceSizesButton(viewModel: viewModel, locale: locale)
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
    }
}
