//
//  DevicePreviewSheet.swift
//  Atlas
//

import SwiftUI

/// Preview's sheet for an app without an iPhone version (board 116,
/// README-DS §31): the page of the app's own device, at the size of the
/// wrist on Apple Watch and a landscape page on the Mac and Apple Vision
/// Pro. Now · After the Push shows only when something waits in Review &
/// Push, and what changes has the accent's edge. Read only; Done, Esc or
/// Space close it.
struct DevicePreviewSheet: View {
    let viewModel: ScreenshotsViewModel
    let locale: StoreLocale
    let platform: DevicePagePlatform

    @Environment(ChangeQueue.self) private var queue: ChangeQueue?
    @State private var window = DevicePreviewLayout.currentWindow
    @State private var side = DevicePreviewSide.after
    /// Real size is where it opens, each time.
    @State private var isLarger: Bool
    @State private var ratings = StoreRatings.unchecked
    @State private var images = DevicePreviewImages()
    /// Add Screenshots… opens once this sheet is gone.
    @State private var addsScreenshots = false

    init(viewModel: ScreenshotsViewModel, locale: StoreLocale, platform: DevicePagePlatform, side: DevicePreviewSide = .after, isLarger: Bool = false) {
        self.viewModel = viewModel
        self.locale = locale
        self.platform = platform
        _side = State(initialValue: side)
        _isLarger = State(initialValue: isLarger)
    }

    var body: some View {
        let layout = DevicePreviewLayout(platform: platform, window: window)
        let preview = viewModel.devicePreview(platform, locale: locale, changes: queue?.changes(for: viewModel.app.id, section: .storePage) ?? [])
        VStack(spacing: 0) {
            DevicePreviewHeader(
                subtitle: platform.subtitle(localeName: locale.name), changeCount: preview.changes.count, side: $side
            )
            FittingScrollView(maxHeight: layout.bodyMaxHeight) {
                content(preview, layout: layout)
                    .padding(.horizontal, Spacing.xLarge)
                    .padding(.top, Spacing.tiny)
                    .padding(.bottom, Spacing.large)
            }
            Divider()
            footer
        }
        .frame(width: layout.width)
        .background { SheetParentSizeReader { window = $0 } }
        .onExitCommand(perform: close)
        .task(id: preview.images) {
            let width = Int((platform.shotSize(isSmall: false).width * largestScale * 2).rounded())
            await images.load(preview.images) { await viewModel.devicePageImage($0, pixelWidth: width) }
        }
        .task(id: locale) {
            let found = await viewModel.services.storeRatings(for: viewModel.app, countries: [locale.regionCode])
            guard !Task.isCancelled else { return }
            ratings = found
        }
        .onDisappear {
            guard addsScreenshots else { return }
            viewModel.handSheet = .add([])
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("On the App Store", comment: "kind:title"))
        .accessibilityIdentifier("screenshots.preview")
    }

    private var largestScale: CGFloat { platform == .watch ? Metrics.watchPageLargerScale : 1 }

    @ViewBuilder
    private func content(_ preview: DevicePreview, layout: DevicePreviewLayout) -> some View {
        let page = preview.page(side)
        let rating = DevicePageRating(ratings: ratings, locale: locale)
        let note = DevicePreviewNote(
            preview: preview, side: side, platform: platform, locale: locale, primary: viewModel.context.primaryLocale,
            isOnAppStore: viewModel.shotsPlace == .onAppStore
        )
        if platform == .watch {
            HStack(alignment: .top, spacing: layout.isSmall ? Metrics.watchPreviewGapSmall : Metrics.watchPreviewGap) {
                WatchPage(
                    viewModel: viewModel, page: page, rating: rating, locale: locale, images: images, isLarger: isLarger, onAdd: addAction
                )
                WatchPreviewSide(
                    viewModel: viewModel, page: page, images: images, note: note.text, isSmall: layout.isSmall, isLarger: $isLarger, onAdd: addAction
                )
            }
        } else {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                LandscapePage(
                    viewModel: viewModel, platform: platform, page: page, rating: rating, locale: locale, images: images,
                    isSmall: layout.isSmall, onAdd: addAction
                )
                if let text = note.text {
                    Text(verbatim: text)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("screenshots.preview.note")
                }
                if page.shots.isEmpty, let addAction { AddScreenshotsButton(action: addAction) }
            }
        }
    }

    /// Nil while the screenshots can't change.
    private var addAction: (() -> Void)? {
        guard viewModel.canEditShots(on: platform.display) else { return nil }
        return {
            addsScreenshots = true
            close()
        }
    }

    private var footer: some View {
        HStack(spacing: Spacing.small) {
            Text("Apple decides the exact layout.", comment: "kind:hint · Preview sheet's footer")
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("screenshots.preview.footer")
            Button(String(localized: "Done", comment: "kind:button"), action: close)
                .primaryButton(isDefault: true)
                .accessibilityIdentifier("screenshots.preview.done")
        }
        .padding(Spacing.large)
        .background { PreviewCloseKeys(close: close) }
    }

    private func close() {
        viewModel.viewState.isPreviewPresented = false
    }
}
