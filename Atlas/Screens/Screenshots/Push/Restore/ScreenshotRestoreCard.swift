//
//  ScreenshotRestoreCard.swift
//  Atlas
//

import SwiftUI

/// Comes back or Comes off in Restore previous screenshots: how many and at
/// which size, and the screenshots. The ones that come off are dimmed.
struct ScreenshotRestoreCard: View {
    /// A screenshot in the card; its image comes when it's loaded.
    struct Shot: Identifiable {
        var id: String
        var image: CGImage?
        var size: PixelSize
    }

    let title: String
    let detail: String
    /// Said in place of the screenshots when there are none.
    let empty: String
    let spoken: String
    let isLeaving: Bool
    let shots: [Shot]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            FlowLayout(spacing: Spacing.small, lineSpacing: 2) {
                Text(title)
                    .atlasTextStyle(.headline)
                if !shots.isEmpty {
                    Text(detail)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .monospacedDigit()
                }
            }
            if shots.isEmpty {
                Text(empty)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                FlowLayout(alignment: .top, spacing: Spacing.xSmall, lineSpacing: Spacing.xSmall) {
                    ForEach(shots) { shot in
                        ScreenshotThumbnail(image: shot.image, width: width(shot.size), aspect: aspect(shot.size), isLoading: true)
                    }
                }
                .opacity(isLeaving ? Metrics.watchComesOffOpacity : 1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.medium)
        .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.banner, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(shots.isEmpty ? "\(title): \(empty)" : spoken))
        .accessibilityIdentifier(isLeaving ? "restore.comesOff" : "restore.comesBack")
    }

    private func width(_ size: PixelSize) -> CGFloat {
        size.isLandscape || size.aspectRatio < Self.tabletRatio && size.width > Self.watchWidth
            ? Metrics.reviewRestoreTabletThumbWidth : Metrics.reviewRestoreThumbWidth
    }

    private func aspect(_ size: PixelSize) -> CGFloat {
        size.width > 0 ? CGFloat(size.height) / CGFloat(size.width) : 2
    }

    /// iPads are squarer than iPhones, and so are watches, which are small.
    private static let tabletRatio = 1.5
    private static let watchWidth = 1000
}
