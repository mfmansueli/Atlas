//
//  WorkspaceServices+Debug.swift
//  Atlas
//

#if DEBUG
import Foundation

extension WorkspaceServices {
    /// The sample account's canned data for every section; replace single
    /// services to reach a state (`var services = .debug; services.pricing = …`).
    static var debug: WorkspaceServices {
        WorkspaceServices(
            appList: DebugAppListServices(),
            pricing: DebugPricingServices(),
            storePage: DebugStorePageServices(),
            appInformation: DebugAppInformationServices(),
            retention: DebugRetentionServices(),
            appPriceAvailability: DebugAppPriceAvailabilityServices(),
            analytics: DebugAnalyticsServices(),
            reviews: DebugReviewsServices(),
            release: DebugReleaseServices(),
            inAppEvents: DebugInAppEventsServices(),
            productPages: DebugProductPagesServices(),
            nominations: DebugNominationsServices(),
            promotedPurchases: DebugPromotedPurchasesServices(),
            push: DebugPushTransport()
        )
    }

    /// The same services with one version for every page: the Store Page and
    /// App Information follow the release card's, which moves on as its
    /// buttons are pressed. A Store Page without a next version takes the
    /// release card along.
    @MainActor
    func followingOneVersion() -> WorkspaceServices {
        guard let state = (release as? DebugReleaseServices)?.state else { return self }
        var services = self
        if var storePage = services.storePage as? DebugStorePageServices, storePage.releaseState == nil {
            if !storePage.hasEditableVersion { state.phase = .notStarted }
            storePage.releaseState = state
            services.storePage = storePage
        }
        if var information = services.appInformation as? DebugAppInformationServices, information.releaseState == nil {
            information.releaseState = state
            services.appInformation = information
        }
        return services
    }
}
#endif
