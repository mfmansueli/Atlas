//
//  DevicePageShotRow.swift
//  Atlas
//

import SwiftUI

/// A page's screenshots in a row that scrolls to the page's edges, also
/// with ← and → once it has the keyboard. VoiceOver reads each with its
/// place, and "not pushed" on a new one.
struct DevicePageShotRow: View {
    let viewModel: ScreenshotsViewModel
    let page: DevicePage
    let images: DevicePreviewImages
    let size: CGSize
    let radius: CGFloat
    let gap: CGFloat
    /// The page's padding, which the row crosses on both sides.
    let bleed: CGFloat
    var edge = Palette.accent
    var edgeWidth = Metrics.devicePreviewNewEdge

    @Environment(\.layoutDirection) private var layoutDirection
    /// The screenshot at the row's start.
    @State private var position: Int?

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: gap) {
                ForEach(page.shots) { shot in
                    DevicePageShotImage(
                        image: images.images[shot.image] ?? viewModel.devicePageThumbnail(shot.image),
                        isLoading: !images.unavailable.contains(shot.image),
                        size: size, radius: radius, isNew: shot.isNew, edge: edge, edgeWidth: edgeWidth
                    )
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: shot.accessibilityText(of: page.shots.count)))
                    .accessibilityAddTraits(.isImage)
                    .accessibilityIdentifier("screenshots.preview.shot.\(shot.position)")
                }
            }
            .scrollTargetLayout()
        }
        .contentMargins(.horizontal, bleed, for: .scrollContent)
        .scrollPosition(id: $position, anchor: .leading)
        .scrollIndicators(.never)
        .frame(height: size.height)
        .padding(.horizontal, -bleed)
        .focusable()
        .onMoveCommand { direction in
            guard let step = VersionTabs.step(for: direction, isRightToLeft: layoutDirection == .rightToLeft) else { return }
            position = min(max((position ?? 1) + step, 1), page.shots.count)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Screenshots on the App Store page", comment: "kind:accessibility-label"))
        .accessibilityIdentifier("screenshots.preview.shots")
    }
}
