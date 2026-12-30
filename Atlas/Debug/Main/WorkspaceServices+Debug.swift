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
            appList: SampleAppListServices(),
            pricing: SamplePricingServices(),
            storePage: SampleStorePageServices(),
            appInformation: SampleAppInformationServices(),
            retention: SampleRetentionServices(),
            appPriceAvailability: SampleAppPriceAvailabilityServices(),
            analytics: SampleAnalyticsServices(),
            reviews: SampleReviewsServices(),
            release: SampleReleaseServices(),
            inAppEvents: SampleInAppEventsServices(),
            productPages: SampleProductPagesServices(),
            nominations: SampleNominationsServices(),
            promotedPurchases: SamplePromotedPurchasesServices(),
            push: DebugPushTransport()
        )
    }

    /// The same services with one version for every page: the Store Page and
    /// App Information follow the release card's, which moves on as its
    /// buttons are pressed. A Store Page without a next version takes the
    /// release card along.
    @MainActor
    func followingOneVersion() -> WorkspaceServices {
        guard let state = (release as? SampleReleaseServices)?.state else { return self }
        var services = self
        if var storePage = services.storePage as? SampleStorePageServices, storePage.releaseState == nil {
            if !storePage.hasEditableVersion { state.phase = .notStarted }
            storePage.releaseState = state
            services.storePage = storePage
        }
        if var information = services.appInformation as? SampleAppInformationServices, information.releaseState == nil {
            information.releaseState = state
            services.appInformation = information
        }
        return services
    }
}
#endif
