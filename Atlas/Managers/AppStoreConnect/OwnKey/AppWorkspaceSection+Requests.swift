//
//  AppWorkspaceSection+Requests.swift
//  Atlas
//

import Foundation

/// Which App Store Connect requests are a section's own, to know which
/// page a refusal (403) is about.
extension AppWorkspaceSection {
    /// The read the page can't open without; nil when it has none of its
    /// own (the Overview puts together what the others read).
    func firstRead(appID: StoreApp.ID) -> String? {
        switch self {
        case .overview: nil
        case .storePage, .screenshots: "/v1/apps/\(appID)/appStoreVersions"
        case .productPages: "/v1/apps/\(appID)/appCustomProductPages"
        case .inAppEvents: "/v1/apps/\(appID)/appEvents"
        case .nominations: "/v1/nominations"
        case .appInformation: "/v1/apps/\(appID)/appInfos"
        case .subscriptionPricing: "/v1/apps/\(appID)/subscriptionGroups"
        case .reviews: "/v1/apps/\(appID)/customerReviews"
        case .analytics: "/v1/apps/\(appID)/analyticsReportRequests"
        }
    }

    /// The section that makes the write at `path`
    /// ("/v1/subscriptionPrices/…" → Pricing); nil for what belongs to none
    /// (submissions, builds).
    static func changed(byPath path: String) -> AppWorkspaceSection? {
        guard let resource = path.split(separator: "/").dropFirst().first else { return nil }
        return writes.first { resource.hasPrefix($0.prefix) }?.section
    }

    /// Resource names by their start, the longer ones first.
    private static let writes: [(prefix: String, section: AppWorkspaceSection)] = [
        ("appStoreVersionLocalizations", .storePage),
        ("appInfoLocalizations", .storePage),
        ("appCustomProductPage", .productPages),
        ("appScreenshot", .screenshots),
        ("appPreview", .screenshots),
        ("appEvent", .inAppEvents),
        ("nominations", .nominations),
        ("appInfos", .appInformation),
        ("appTags", .appInformation),
        ("ageRatingDeclarations", .appInformation),
        ("appStoreReviewDetails", .appInformation),
        ("appStoreReviewAttachments", .appInformation),
        ("subscription", .subscriptionPricing),
        ("inAppPurchase", .subscriptionPricing),
        ("appPriceSchedules", .subscriptionPricing),
        ("customerReviewResponses", .reviews),
        ("analyticsReportRequests", .analytics),
    ]
}
