//
//  DeviceCapturesEmptyCard.swift
//  Atlas
//

import SwiftUI

/// The Captures page before the first capture of an app on Apple Watch or
/// Apple Vision Pro: what becomes of a capture, then Import Captures… and
/// Capture with Claude Code…, and the sizes Apple takes.
struct DeviceCapturesEmptyCard: View {
    @Bindable var viewModel: ScreenshotsViewModel
    /// Files are over the page.
    let isTargeted: Bool

    private var model: DeviceCapturesViewModel { viewModel.deviceCaptures }

    var body: some View {
        let device = model.device
        Card(padding: 0) {
            VStack(spacing: Spacing.xSmall) {
                DeviceCaptureFlow(device: device, image: watchImage)
                    .padding(.bottom, Spacing.large)
                Text(model.emptyTitle)
                    .atlasTextStyle(.title3)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("captures.device.title")
                Text(text)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: Metrics.captureEmptyTextMaxWidth)
                FlowLayout(alignment: .center, spacing: Spacing.small, lineSpacing: Spacing.small) {
                    Button(String(localized: "Import Captures…", comment: "kind:button")) { model.startImport() }
                        .primaryButton()
                        .disabled(!viewModel.canEditShots || model.isReading)
                        .accessibilityIdentifier("captures.device.import")
                    if viewModel.canEditShots {
                        ScreenshotsMakeButton(
                            viewModel: viewModel, showsName: true, identifier: "captures.device.make",
                            name: String(localized: "Capture with Claude Code…", comment: "kind:button · Captures, starts Autopilot")
                        )
                    }
                }
                .padding(.top, Spacing.medium)
                Text(sizesText)
                    .atlasTextStyle(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(Palette.label2)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Spacing.small)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, Spacing.xLarge)
            .padding(.top, Metrics.captureEmptyTopPadding)
            .padding(.bottom, Metrics.captureEmptyBottomPadding)
        }
        .overlay {
            if isTargeted {
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(Palette.accent, lineWidth: Metrics.screenshotStateRing)
            }
        }
        .accessibilityIdentifier("captures.device.empty")
    }

    private var text: String {
        model.device.spec.pieces.captures == .finished
            ? String(
                localized: "On Apple Watch, the capture is the finished screenshot. Atlas adds no text and no frame.",
                comment: "kind:description · Captures, Apple Watch"
            )
            : String(
                localized: "Atlas puts each capture in a window and writes its caption on top, in every language.",
                comment: "kind:description · Captures, Apple Vision Pro"
            )
    }

    private var sizesText: String {
        let spec = model.device.spec
        return spec.acceptedSizes.count > 1
            ? String(
                localized: "PNG or JPEG, all in one of the \(spec.acceptedSizes.count) \(spec.name) sizes.",
                comment: "kind:description · Captures, under Import Captures"
            )
            : String(localized: "PNG or JPEG, \(spec.mainSizeTitle).", comment: "kind:description · Captures, under Import Captures")
    }

    /// The app's first Apple Watch screenshot in the page's language.
    private var watchImage: CGImage? {
        let device = model.device
        guard device.spec.pieces.captures == .finished else { return nil }
        return viewModel.handPageItems(locale: model.locale.code, displayType: device.displayType)
            .first { !$0.isDeleted }
            .flatMap { viewModel.thumbnail(for: $0.cell) }
    }
}
