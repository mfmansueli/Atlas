//
//  ScreenshotSizeSwapRow.swift
//  Atlas
//

import SwiftUI

/// One side of an Apple Watch size change in Review & Push: what goes up or
/// what comes off, with its pill and a screenshot of it. What comes off is
/// dimmed. The screenshot opens the set large.
struct ScreenshotSizeSwapRow: View {
    let title: String
    let detail: String
    let pill: String
    let isLeaving: Bool
    let spoken: String
    let image: CGImage?
    /// Height ÷ width.
    let aspect: CGFloat
    let isLoading: Bool
    let onOpen: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: Spacing.medium) {
            Button(action: onOpen) {
                ScreenshotThumbnail(image: image, width: Metrics.watchSwapThumbWidth, aspect: aspect, isLoading: isLoading)
                    .opacity(isLeaving ? Metrics.watchComesOffOpacity : 1)
            }
            .buttonStyle(.plain)
            .help(String(localized: "Click to see it larger"))
            .accessibilityLabel(Text("Show Larger"))
            VStack(alignment: .leading, spacing: 2) {
                FlowLayout(spacing: Spacing.small, lineSpacing: 2) {
                    Text(title)
                        .atlasTextStyle(.headline)
                        .monospacedDigit()
                    Pill(text: pill, style: isLeaving ? .neutral : .accent)
                }
                Text(detail)
                    .atlasTextStyle(.subheadline)
                    .foregroundStyle(Palette.label2)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(spoken))
            .accessibilityValue(Text(detail))
        }
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.small)
    }
}
