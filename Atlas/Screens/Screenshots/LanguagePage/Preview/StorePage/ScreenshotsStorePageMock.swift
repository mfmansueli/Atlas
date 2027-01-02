//
//  ScreenshotsStorePageMock.swift
//  Atlas
//

import SwiftUI

/// A language's App Store page as people see it, from the Screenshots page:
/// the header when it has one, icon, name, subtitle and Get, ratings, age
/// and category, the App Preview and screenshots, the In-App Event live now,
/// the texts, then "In search results". Read only: nothing in it opens or
/// edits anything.
///
/// Now (`showsSuggested` false) draws only what's live; Suggested draws the
/// suggested captions on the screenshots and the header and search artwork
/// waiting in Review & Push, marked Not pushed. The page keeps Apple's own
/// sizes on purpose (README-DS §17): it copies Apple's page, not Atlas's UI.
struct ScreenshotsStorePageMock: View {
    let viewModel: ScreenshotsViewModel
    let locale: StoreLocale
    let showsSuggested: Bool
    /// The device whose screenshots the row shows; nil shows iPhone's.
    var displayType: ScreenshotDisplayType?
    /// Stops after the screenshots and the event, as beside a page.
    var isCompact = false

    @Environment(AppSummaryStore.self) private var summaries: AppSummaryStore?
    @Environment(InAppEventsStore.self) private var events: InAppEventsStore?
    @State private var ratings = StoreRatings.unchecked

    private struct RatingKey: Hashable {
        var appID: String
        var country: String
    }

    var body: some View {
        page
            .task(id: RatingKey(appID: viewModel.app.id, country: locale.regionCode)) {
                let loaded = await StoreRatingLookup().ratings(appID: viewModel.app.id, countries: [locale.regionCode])
                guard !Task.isCancelled else { return }
                ratings = loaded
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("screenshots.preview.page")
    }

    @ViewBuilder
    private var page: some View {
        let services = viewModel.services
        let app = viewModel.app
        let localizations = viewModel.context.localizations
        let primary = viewModel.context.primaryLocale
        if let content = viewModel.storeContent {
            let model = model(content)
            AppStorePreviewArtworkReader(
                services: services, app: app, localizations: localizations, locale: locale, primary: primary,
                knownDocument: viewModel.document, showsWaitingChanges: showsSuggested, searchDisplay: viewModel.searchDisplay
            ) { artwork in
                VStack(spacing: Spacing.medium) {
                    AppStorePagePreview(
                        model: model, appName: app.name, icon: app.icon, isCompact: isCompact,
                        headerArt: .shown(artwork, services: services, app: app, onOpen: nil)
                    ) {
                        AppStorePreviewShots(
                            services: services, app: app, localizations: localizations, locale: locale, primary: primary,
                            showsSuggested: showsSuggested, displayType: displayType
                        )
                    }
                    AppStorePreviewSearchCard(services: services, app: app, model: model, artwork: artwork)
                }
            }
        } else {
            ImageLoadingTile(isLoading: true, systemImage: nil)
                .frame(height: Metrics.storePreviewSkeletonHeight)
                .clipShape(RoundedRectangle(cornerRadius: Radius.sheet, style: .continuous))
                .accessibilityLabel(Text("Loading the App Store page", comment: "kind:label"))
        }
    }

    /// The live texts, with the ratings, age, category, purchases and the
    /// event the App Store shows around them.
    private func model(_ content: StorePageContent) -> AppStorePreviewModel {
        var model = AppStorePreviewModel(content: content, locale: locale)
        model.ratings = ratings
        let appID = viewModel.app.id
        model.addFacts(appInformation: summaries?.appInformation[appID]?.value, pricing: summaries?.pricing[appID]?.value)
        model.liveEvent = AppStoreLiveEvent.happening(in: events?.lastRead(for: appID) ?? [], locale: locale, now: .now, appID: appID)
        return model
    }
}
