//
//  WorkspaceServices+Waits.swift
//  Atlas
//

import Foundation

/// The sections' reads when Apple asks for fewer requests (README-DS §35).
extension WorkspaceServices {
    /// These services for what `section` shows: a read Apple refuses for
    /// too many requests waits and goes on by itself (`AppleWaitCenter`).
    /// Whoever isn't handed these is refused at once: the sidebar's
    /// numbers, the work in the background, a push and the tools assistants
    /// call.
    func waiting(as section: AppWorkspaceSection) -> WorkspaceServices {
        guard waits != nil, let client = client?.waiting(as: section) else { return self }
        // The same split as `sharingReads`.
        let sharing = client.sharingReads
        var services = self
        services.storePage = LiveStorePageServices(client: sharing)
        services.appInformation = LiveAppInformationServices(client: sharing.limited(to: .appInformation))
        services.reviews = LiveReviewsServices(client: sharing)
        services.productPages = LiveProductPagesServices(client: sharing)
        services.nominations = LiveNominationsServices(client: sharing)
        services.pricing = (pricing as? LivePricingServices)?.reading(with: sharing) ?? pricing
        services.appPriceAvailability = LiveAppPriceAvailabilityServices(client: sharing)
        services.retention = LiveRetentionServices(client: client)
        services.promotedPurchases = LivePromotedPurchasesServices(client: client)
        services.analytics = LiveAnalyticsServices(client: client)
        services.inAppEvents = LiveInAppEventsServices(client: client)
        return services
    }

    /// Reads the app list, again by itself for as long as Apple asks for
    /// fewer requests. It keeps its own errors.
    func load(_ library: AppListViewModel, as section: AppWorkspaceSection) async {
        try? await outlasting(as: section) {
            await library.load()
            if let refused = library.lastError as? AppStoreConnectError, refused == .rateLimited { throw refused }
        }
    }

    /// Something the window reads itself, as part of `section`: asked again
    /// by itself when Apple refuses it for too many requests.
    func outlasting<Value: Sendable>(
        as section: AppWorkspaceSection, _ ask: @MainActor () async throws -> Value
    ) async throws -> Value {
        guard let client, waits != nil else { return try await ask() }
        return try await client.waiting(as: section).waiting(ask)
    }
}
