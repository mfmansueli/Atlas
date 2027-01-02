//
//  LandscapePage.swift
//  Atlas
//

import SwiftUI

/// The App Store page on the Mac and Apple Vision Pro (README-DS §31):
/// icon, name, subtitle, rating and Get, the screenshots in a row that
/// scrolls, and the description. The icon is round on Apple Vision Pro. It
/// follows Light and Dark.
struct LandscapePage: View {
    let viewModel: ScreenshotsViewModel
    let platform: DevicePagePlatform
    let page: DevicePage
    let rating: DevicePageRating
    let locale: StoreLocale
    let images: DevicePreviewImages
    let isSmall: Bool
    /// Nil while the screenshots can't change.
    var onAdd: (() -> Void)?

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.popover, style: .continuous)
        VStack(alignment: .leading, spacing: Metrics.landscapePageGap) {
            identity
            shots
            if !page.texts.description.isEmpty {
                Text(verbatim: page.texts.description)
                    .atlasTextStyle(.body)
                    .foregroundStyle(Palette.label2)
                    .lineLimit(Metrics.landscapePageDescriptionLines)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, Spacing.xLarge)
        .padding(.top, Metrics.landscapePageTopPadding)
        .padding(.bottom, Spacing.large)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.content, in: shape)
        .clipShape(shape)
        .overlay { shape.strokeBorder(Palette.separator2, lineWidth: Metrics.devicePreviewHairline) }
        .environment(\.layoutDirection, locale.isRTL ? .rightToLeft : .leftToRight)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: page.accessibilityText(on: platform, rating: rating)))
        .accessibilityIdentifier("screenshots.preview.page")
    }

    private var identity: some View {
        HStack(alignment: .center, spacing: Spacing.medium) {
            icon
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: page.texts.name)
                    .atlasTextStyle(.title2)
                    .foregroundStyle(Palette.label)
                Group {
                    if !page.texts.subtitle.isEmpty { Text(verbatim: page.texts.subtitle) }
                    if let line = rating.line { Text(verbatim: line).monospacedDigit() }
                }
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(verbatim: AppStoreWords.words(for: locale.code).get)
                .atlasTextStyle(.headline)
                .foregroundStyle(Palette.accentText)
                .lineLimit(1)
                .padding(.horizontal, Metrics.landscapePageGetPadding)
                .frame(height: Metrics.landscapePageGetHeight)
                .background(Palette.fill2, in: Capsule())
                .fixedSize()
        }
        // The page's own label says all of it.
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var icon: some View {
        let tile = AppIconTile(name: page.texts.name, icon: viewModel.app.icon, size: Metrics.landscapePageIcon)
        if platform.hasRoundIcon {
            tile.clipShape(Circle())
        } else {
            tile
        }
    }

    @ViewBuilder
    private var shots: some View {
        let size = platform.shotSize(isSmall: isSmall)
        if page.shots.isEmpty {
            DevicePageEmptySlot(size: size, height: size.height, radius: platform.shotRadius, onAdd: onAdd)
        } else {
            DevicePageShotRow(
                viewModel: viewModel, page: page, images: images, size: size, radius: platform.shotRadius,
                gap: Metrics.landscapePageShotGap, bleed: Spacing.xLarge
            )
        }
    }
}
