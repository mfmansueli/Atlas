//
//  ScreenshotHandSetView.swift
//  Atlas
//

import SwiftUI

/// One language's set on the device in the menu, to change by hand (board
/// 93A/94): the selected screenshot's bar, the banner of a device without
/// screenshots (or of a language that uses the primary one's), then the
/// App Previews first (as on the App Store; clicking one plays it), the
/// screenshots in the device's proportions and the empty slot "5 more
/// allowed", wrapping onto more rows. On iPhone Duo each display shows its
/// own screenshots, by their size. Files dropped anywhere on the set are
/// added. While Apple has the version, only the screenshots, to look at.
struct ScreenshotHandSetView: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let locale: StoreLocale
    /// The page is under 760 pt: smaller Mac and Apple Vision Pro
    /// screenshots.
    var isCompact = false

    @Environment(ChangeQueue.self) private var queue
    @State private var isTargeted = false
    /// The App Preview playing in its sheet.
    @State private var playing: LanguagePageAppPreview?

    private var device: DeviceSpec.Device { viewModel.viewState.device }
    private var display: ScreenshotDisplayType { device.displayType }
    /// False while Apple has the version: the set as it was sent, to look at.
    private var canEdit: Bool { viewModel.canEditShots }

    var body: some View {
        let items = viewModel.handDeviceItems(locale: locale.code, device: device)
        // The set's 10 places are shared by iPhone Duo's two displays.
        let keptInSet = viewModel.ownCount(locale: locale.code, displayType: display)
        let previews = viewModel.pageAppPreviews(locale: locale.code, displayType: display, queue: queue)
        VStack(alignment: .leading, spacing: Spacing.small) {
            if canEdit, let index = items.firstIndex(where: \.isSelected) {
                ScreenshotHandSelectionBar(viewModel: viewModel, item: items[index], index: index, count: items.count)
            }
            if canEdit, let notice = viewModel.deviceEmptyNotice(locale: locale, device: device) {
                ScreenshotDeviceEmptyBanner(viewModel: viewModel, notice: notice)
            } else if let banner = viewModel.handFallbackBanner(locale: locale, displayType: display) {
                ScreenshotHandFallbackBanner(
                    title: banner.title, detail: banner.detail, primaryName: viewModel.primaryLocaleName, canEdit: canEdit,
                    canCopy: viewModel.ownCount(locale: viewModel.context.primaryLocale.code, displayType: display) > 0
                ) {
                    Task { await viewModel.startHandFromPrimary() }
                } onAdd: {
                    viewModel.handSheet = .add([])
                }
            }
            if items.isEmpty, viewModel.isLoading {
                // Not "no screenshots yet" while the live ones are still read:
                // Alba's six live screenshots showed as none for seconds.
                VStack(alignment: .leading, spacing: Spacing.small) {
                    if let line = LoadingCopy.appStoreScreenshots.line {
                        LoadingLine(text: line)
                    }
                    SkeletonTiles(count: 5, width: Metrics.skeletonHandTileWidth)
                }
                .padding(Spacing.medium)
                .frame(maxWidth: .infinity, alignment: .leading)
                .loadingSkeleton(LoadingCopy.appStoreScreenshots, identifier: "screenshots.page.loading")
            } else {
                shots(items, room: ScreenshotHandSet.capacity - keptInSet, previews: previews)
            }
        }
        .padding(isTargeted ? Spacing.xSmall : 0)
        .background {
            if isTargeted {
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .fill(Palette.accentTint)
            }
        }
        .dropDestination(for: URL.self) { urls, _ in
            let files = ScreenshotHandDrop.files(from: urls)
            guard canEdit, !files.isEmpty else { return false }
            viewModel.handSheet = .add(files)
            return true
        } isTargeted: { isTargeted = canEdit && $0 }
        .onChange(of: locale.code) { viewModel.handSelection = nil }
        .onChange(of: viewModel.viewState.device) { viewModel.handSelection = nil }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.hand.set")
        .sheet(item: $playing) { preview in
            LanguagePageAppPreviewPlayerSheet(item: preview, localeName: locale.name)
        }
    }

    private func shots(_ items: [ScreenshotHandPageItem], room: Int, previews: [LanguagePageAppPreview]) -> some View {
        let heights = items.map { ScreenshotDeviceThumbnail.height(for: device, size: viewModel.handPixelSize(of: $0.cell), isCompact: isCompact) }
        let rowHeight = heights.max()
            ?? ScreenshotDeviceThumbnail.height(for: device, size: viewModel.pixelSize(for: display), isCompact: isCompact)
        let isPhone = ScreenshotDeviceThumbnail.style(for: device) == .phone
        let lineSpacing = isPhone ? Spacing.medium : Metrics.screenshotRowGap
        return FlowLayout(alignment: .top, spacing: Spacing.medium, lineSpacing: lineSpacing) {
            ForEach(previews) { preview in
                LanguagePageAppPreviewTile(item: preview, services: viewModel.services, height: rowHeight) { playing = preview }
            }
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                LanguagePageThumbnail(
                    viewModel: viewModel, item: item, localeName: locale.name, device: device,
                    width: ScreenshotDeviceThumbnail.width(for: device, isCompact: isCompact), height: heights[index], number: index + 1
                )
            }
            if canEdit, room > 0 {
                ScreenshotHandAddTile(
                    room: room, height: rowHeight, width: ScreenshotDeviceThumbnail.addTileWidth(for: device, isCompact: isCompact),
                    cornerRadius: isPhone ? Radius.card : ScreenshotDeviceThumbnail.cornerRadius(for: device), isTight: isCompact && !isPhone
                ) {
                    viewModel.handSheet = .add([])
                } onDrop: { files in
                    viewModel.handSheet = .add(files)
                }
            }
        }
        .padding(.vertical, Spacing.xxSmall)
        .frame(maxWidth: .infinity, alignment: .leading)
        .environment(\.layoutDirection, locale.isRTL ? .rightToLeft : .leftToRight)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.page.shots")
    }
}
