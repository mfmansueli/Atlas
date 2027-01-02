//
//  WatchPage.swift
//  Atlas
//

import SwiftUI

/// The App Store page on Apple Watch (README-DS §31), at the size of the
/// wrist or one and a half times it: icon, name, subtitle, Get, rating,
/// screenshots and description on black, in Light too. No crown and no
/// strap: it's a page, not a drawing of the watch. It scrolls.
struct WatchPage: View {
    let viewModel: ScreenshotsViewModel
    let page: DevicePage
    let rating: DevicePageRating
    let locale: StoreLocale
    let images: DevicePreviewImages
    let isLarger: Bool
    /// Nil while the screenshots can't change.
    var onAdd: (() -> Void)?

    var body: some View {
        let scale = isLarger ? Metrics.watchPageLargerScale : 1
        let outer = Metrics.watchPageOuterSize
        ScrollView(.vertical) { content }
            .scrollIndicators(.never)
            .frame(width: Metrics.watchPageSize.width, height: Metrics.watchPageSize.height)
            .background(Palette.watchPage)
            .clipShape(RoundedRectangle(cornerRadius: Metrics.watchPageRadius, style: .continuous))
            .padding(Metrics.watchPageEdge)
            .background(
                Palette.watchPageEdge, in: RoundedRectangle(cornerRadius: Metrics.watchPageRadius + Metrics.watchPageEdge, style: .continuous)
            )
            .environment(\.colorScheme, .dark)
            .environment(\.layoutDirection, locale.isRTL ? .rightToLeft : .leftToRight)
            .scaleEffect(scale, anchor: .topLeading)
            .frame(width: outer.width * scale, height: outer.height * scale, alignment: .topLeading)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(verbatim: page.accessibilityText(on: .watch, rating: rating)))
            .accessibilityIdentifier("screenshots.preview.page")
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            VStack(alignment: .leading, spacing: Spacing.small) {
                topLine
                identity
                get
                if let line = rating.line {
                    Text(verbatim: line)
                        .atlasTextStyle(.callout)
                        .monospacedDigit()
                        .foregroundStyle(Palette.label2)
                }
            }
            // The page's own label says all of it.
            .accessibilityHidden(true)
            shots
            if !page.texts.description.isEmpty {
                Text(verbatim: page.texts.description)
                    .atlasTextStyle(.body)
                    .foregroundStyle(Palette.label)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.top, Spacing.large)
        .padding(.horizontal, Spacing.medium)
        .padding(.bottom, Metrics.watchPageBottomPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Back and the time, as watchOS has them over every page.
    private var topLine: some View {
        HStack {
            Image(systemName: "chevron.backward")
                .foregroundStyle(Palette.accentText)
            Spacer(minLength: 0)
            Text(verbatim: "10:09")
                .monospacedDigit()
                .foregroundStyle(Palette.label)
        }
        .atlasTextStyle(.headline)
        .padding(.horizontal, Metrics.watchPageTopInset)
    }

    private var identity: some View {
        HStack(spacing: Metrics.watchPageIconGap) {
            AppIconTile(name: page.texts.name, icon: viewModel.app.icon, size: Metrics.watchPageIcon)
                .clipShape(Circle())
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: page.texts.name)
                    .atlasTextStyle(.title3)
                    .foregroundStyle(Palette.label)
                if !page.texts.subtitle.isEmpty {
                    Text(verbatim: page.texts.subtitle)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var get: some View {
        Text(verbatim: AppStoreWords.words(for: locale.code).get)
            .atlasTextStyle(.title3)
            .foregroundStyle(Palette.accentText)
            .lineLimit(1)
            .frame(maxWidth: .infinity)
            .frame(height: Metrics.watchPageGetHeight)
            .background(Palette.fill3, in: Capsule())
    }

    /// The row goes on past the page's edge, so it shows there's more.
    @ViewBuilder
    private var shots: some View {
        if page.shots.isEmpty {
            DevicePageEmptySlot(size: nil, height: Metrics.watchPageSlotHeight, radius: Metrics.watchPageShotRadius, onAdd: onAdd)
        } else {
            DevicePageShotRow(
                viewModel: viewModel, page: page, images: images, size: Metrics.watchPageShot, radius: Metrics.watchPageShotRadius,
                gap: Metrics.watchPageShotGap, bleed: Spacing.medium, edge: Palette.accentText, edgeWidth: Metrics.watchPageNewEdge
            )
        }
    }
}
