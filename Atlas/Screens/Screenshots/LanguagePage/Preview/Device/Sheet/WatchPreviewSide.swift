//
//  WatchPreviewSide.swift
//  Atlas
//

import SwiftUI

/// Beside the watch page: what its size says, every screenshot in its
/// order, what changes, and Show Larger.
struct WatchPreviewSide: View {
    let viewModel: ScreenshotsViewModel
    let page: DevicePage
    let images: DevicePreviewImages
    let note: String?
    let isSmall: Bool
    @Binding var isLarger: Bool
    /// Nil while the screenshots can't change.
    var onAdd: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(verbatim: title)
                    .atlasTextStyle(.title3)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("screenshots.preview.size")
                Text(verbatim: detail)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
            }
            .fixedSize(horizontal: false, vertical: true)
            if page.shots.isEmpty {
                if let onAdd { AddScreenshotsButton(action: onAdd) }
            } else {
                shots
                if let note {
                    Text(verbatim: note)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("screenshots.preview.note")
                }
                sizeButton
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var title: String {
        if page.shots.isEmpty { return String(localized: "Nothing to show yet", comment: "kind:empty-state") }
        return isLarger
            ? String(localized: "Larger, to check the details", comment: "kind:section-title · Preview on Apple Watch")
            : String(localized: "The size people see", comment: "kind:section-title · Preview on Apple Watch")
    }

    private var detail: String {
        if page.shots.isEmpty { return DevicePreviewNote.missing(on: .watch) }
        return isLarger
            ? String(localized: "One and a half times the size on the wrist.", comment: "kind:description · Preview on Apple Watch")
            : String(
                localized: "The page on the left is as small as on the wrist. If you can’t read a word there, people can’t either.",
                comment: "kind:description · Preview on Apple Watch"
            )
    }

    /// Every screenshot, small, in the page's order. VoiceOver reads them on
    /// the page.
    private var shots: some View {
        let size = isSmall ? Metrics.watchPreviewListShotSmall : Metrics.watchPreviewListShot
        return FlowLayout(alignment: .top, spacing: Metrics.watchPreviewListGap) {
            ForEach(page.shots) { shot in
                DevicePageShotImage(
                    image: images.images[shot.image] ?? viewModel.devicePageThumbnail(shot.image),
                    isLoading: !images.unavailable.contains(shot.image),
                    size: size, radius: Metrics.watchPreviewListShotRadius, isNew: shot.isNew
                )
            }
        }
        .accessibilityHidden(true)
    }

    private var sizeButton: some View {
        Button(
            isLarger
                ? String(localized: "Show Real Size", comment: "kind:button · Preview on Apple Watch")
                : String(localized: "Show Larger", comment: "kind:tooltip")
        ) {
            isLarger.toggle()
        }
        .secondaryButton()
        .fixedSize()
        .accessibilityLabel(
            isLarger
                ? Text("Show Real Size", comment: "kind:button · Preview on Apple Watch")
                : Text("Show Larger, one and a half times", comment: "kind:accessibility-label · Preview on Apple Watch")
        )
        .accessibilityIdentifier("screenshots.preview.larger")
    }
}
