//
//  WorkspaceServices.swift
//  Atlas
//

import Foundation

/// Every feature's services for one connected account, handed from
/// `MainView` down to the sections. `live(client:)` talks to App Store
/// Connect; DEBUG scenes and previews build one from fakes.
@MainActor
struct WorkspaceServices {
    var appList: any AppListServices
    var pricing: any PricingServices
    var storePage: any StorePageServices
    var appInformation: any AppInformationServices
    /// Pricing → Retention: retention messages and offers.
    var retention: any RetentionServices
    /// Pricing's App Price and Availability: the app's own price schedule
    /// and the countries and regions it's sold in.
    var appPriceAvailability: any AppPriceAvailabilityServices
    /// Analytics: Apple's analytics reports and Sales and Trends.
    var analytics: any AnalyticsServices
    /// Reviews: App Store reviews, the replies and the ratings.
    var reviews: any ReviewsServices
    /// The version's way to the App Store: submitting and releasing.
    var release: any ReleaseServices
    /// In-App Events and their texts in every language.
    var inAppEvents: any InAppEventsServices
    /// Custom product pages, and the default page they start from.
    var productPages: any ProductPagesServices
    /// Featuring nominations, and what Atlas suggests them from.
    var nominations: any NominationsServices
    /// Pricing → Promoted: promoted purchases and their pictures.
    var promotedPurchases: any PromotedPurchasesServices
    /// Where Review & Push sends writes.
    var push: any PushTransport
    /// The account's client, for `sharingReads`; nil with made-up data.
    var client: AppStoreConnectClient?
    /// Where the sections' reads wait when Apple asks for fewer requests;
    /// nil with made-up data, which asks Apple nothing.
    var waits: AppleWaitCenter?

    /// Screenshots; they come with the store page's services.
    var screenshots: any ScreenshotsServices { storePage.screenshots }

    static func live(client: AppStoreConnectClient) -> WorkspaceServices {
        WorkspaceServices(
            appList: LiveAppListServices(client: client),
            pricing: LivePricingServices(client: client),
            storePage: LiveStorePageServices(client: client),
            appInformation: LiveAppInformationServices(client: client.limited(to: .appInformation)),
            retention: LiveRetentionServices(client: client),
            appPriceAvailability: LiveAppPriceAvailabilityServices(client: client),
            analytics: LiveAnalyticsServices(client: client),
            reviews: LiveReviewsServices(client: client),
            release: LiveReleaseServices(client: client),
            inAppEvents: LiveInAppEventsServices(client: client),
            productPages: LiveProductPagesServices(client: client),
            nominations: LiveNominationsServices(client: client),
            promotedPurchases: LivePromotedPurchasesServices(client: client),
            push: client,
            client: client,
            waits: client.waits
        )
    }

    /// The same services for the sections and the overview's numbers: the
    /// ones that read the app's versions, app infos, products or prices take
    /// what another just read (`AppStoreConnectReads`). Whoever isn't handed
    /// these asks Apple: a push, the version's state in review, and the
    /// tools assistants call.
    var sharingReads: WorkspaceServices {
        guard let client = client?.sharingReads else { return self }
        var services = self
        services.storePage = LiveStorePageServices(client: client)
        services.appInformation = LiveAppInformationServices(client: client.limited(to: .appInformation))
        services.reviews = LiveReviewsServices(client: client)
        services.productPages = LiveProductPagesServices(client: client)
        services.nominations = LiveNominationsServices(client: client)
        services.pricing = (pricing as? LivePricingServices)?.reading(with: client) ?? pricing
        services.appPriceAvailability = LiveAppPriceAvailabilityServices(client: client)
        return services
    }
}
