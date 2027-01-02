//
//  ScreenshotSetLine.swift
//  Atlas
//

import SwiftUI

/// The set's line (board 115, README-DS §30), in place of the tabs and the
/// device menu for an app without an iPhone or iPad version: the device,
/// its size in pixels, "5 of 10", Required and the note on the left, which
/// wrap; Sizes, Make Screenshots…, Preview and Manage ▾ on the right, in the
/// middle of the line's height. In a small window Make Screenshots… and
/// Preview show their icon only, with the name in VoiceOver and the tooltip.
/// An app on two such devices (Mac and Apple Vision Pro) has the device menu
/// in the name's place. While Apple has the version, only Sizes and Preview
/// stay.
struct ScreenshotSetLine: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let locale: StoreLocale
    /// The page is under 760 pt.
    let isCompact: Bool

    var body: some View {
        HStack(spacing: Spacing.medium) {
            if viewModel.pageDevices.count > 1 {
                ScreenshotDeviceMenu(viewModel: viewModel, locale: locale)
            }
            facts
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            HStack(spacing: Spacing.small) { actions }
                .fixedSize()
        }
        .frame(minHeight: Metrics.screenshotSetLineMinHeight)
        .pageControlSize()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.page.setLine")
    }

    private var facts: some View {
        let device = viewModel.viewState.device
        let spec = device.spec
        let size = viewModel.deviceSize(device, locale: locale.code)
        // All Languages has no one language's count.
        let count = viewModel.pageShowsAll ? nil : viewModel.deviceCount(locale: locale.code, device: device)
        let sizeTitle = DeviceSpec.pixelsTitle(size)
        return FlowLayout(spacing: Spacing.small, lineSpacing: Spacing.xxSmall) {
            if viewModel.pageDevices.count == 1 {
                Text(spec.name)
                    .atlasTextStyle(.headline)
                    .foregroundStyle(Palette.label)
            }
            Text(verbatim: count.map { "\(sizeTitle) · \(viewModel.deviceCountTitle($0))" } ?? sizeTitle)
                .monospacedDigit()
            Pill(text: spec.requirementTitle, style: spec.isRequired && count == 0 ? .danger : .neutral)
            Text(spec.note)
        }
        .atlasTextStyle(.callout)
        .foregroundStyle(Palette.label2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(spec.setLineLabel(size: size, count: count)))
        .accessibilityIdentifier("screenshots.page.spec.summary")
    }

    @ViewBuilder
    private var actions: some View {
        let canEdit = viewModel.canEditShots
        ScreenshotDeviceSizesButton(viewModel: viewModel, locale: locale, showsSymbol: false)
        if canEdit { ScreenshotsMakeButton(viewModel: viewModel, showsName: !isCompact) }
        ScreenshotsPreviewButton(viewModel: viewModel, showsName: !isCompact)
        if canEdit { ScreenshotHandManageMenu(viewModel: viewModel, locale: locale, showsViews: true) }
    }
}
