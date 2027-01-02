//
//  DeviceCaptureFlow.swift
//  Atlas
//

import SwiftUI

/// CaptureFlow (README-DS §32): what becomes of a capture, before any text.
/// On Apple Watch it's already the screenshot; on Apple Vision Pro Atlas
/// puts it in a window under its caption. The app's own picture when it has
/// one, a drawn one otherwise.
struct DeviceCaptureFlow: View {
    let device: DeviceSpec.Device
    /// A real Apple Watch screenshot of the app.
    var image: CGImage?

    private var isFinished: Bool { device.spec.pieces.captures == .finished }

    var body: some View {
        FlowLayout(alignment: .center, spacing: Metrics.captureFlowGap, lineSpacing: Metrics.captureFlowGap) {
            if isFinished {
                figure(title: captureTitle, text: String(localized: "It’s already the screenshot", comment: "kind:label · Captures, Apple Watch")) {
                    watchPicture
                }
            } else {
                figure(title: captureTitle, text: device.spec.mainSizeTitle) { DeviceCaptureExample(style: .room) }
                Image(systemName: "chevron.forward")
                    .font(.title2)
                    .foregroundStyle(Palette.label3)
                figure(
                    title: String(localized: "What Atlas makes", comment: "kind:label · Captures, Apple Vision Pro"),
                    text: String(localized: "A window, and the caption above it", comment: "kind:label · Captures, Apple Vision Pro")
                ) {
                    DeviceCaptureExample(style: .framedRoom)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(accessibilityText))
        .accessibilityAddTraits(.isImage)
        .accessibilityIdentifier("captures.device.flow")
    }

    private var captureTitle: String { String(localized: "Your capture", comment: "kind:label · Captures") }

    private var accessibilityText: String {
        isFinished
            ? String(localized: "Your capture. It’s already the screenshot.", comment: "kind:a11y · Captures, Apple Watch")
            : String(localized: "Your capture becomes a screenshot with a window and a caption above it.", comment: "kind:a11y · Captures, Apple Vision Pro")
    }

    @ViewBuilder
    private var watchPicture: some View {
        if let image {
            Image(decorative: image, scale: 1)
                .resizable()
                .interpolation(.high)
                .scaledToFill()
                .frame(width: Metrics.captureFlowWidthWatch, height: Metrics.captureFlowHeightWatch)
                .background(.black)
                .clipShape(RoundedRectangle(cornerRadius: Metrics.captureFlowRadiusWatch, style: .continuous))
        } else {
            DeviceCaptureExample(style: .watch)
        }
    }

    private func figure(title: String, text: String, @ViewBuilder picture: () -> some View) -> some View {
        VStack(spacing: Spacing.small) {
            picture()
            VStack(spacing: 0) {
                Text(title)
                    .fontWeight(.semibold)
                    .foregroundStyle(Palette.label)
                Text(text)
                    .foregroundStyle(Palette.label2)
            }
            .atlasTextStyle(.callout)
            .monospacedDigit()
            .multilineTextAlignment(.center)
            .frame(maxWidth: Metrics.captureFlowTextMaxWidth)
        }
    }
}
