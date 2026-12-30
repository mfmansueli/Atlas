//
//  AppleRole+Requests.swift
//  Atlas
//

import Foundation

/// Which roles can make a request, from "Required role" on each task's page
/// in App Store Connect Help (read in December 2026). The API's own pages
/// don't say it, so this only words a refusal; nothing is held back by it.
extension AppleRole {
    /// The roles that can send `method` to `path`
    /// ("/v1/customerReviewResponses"), in Apple's order.
    static func able(toSend method: String, path: String) -> [AppleRole] {
        let parts = path.split(separator: "/").dropFirst()
        guard let resource = parts.first else { return managers }
        if resource.hasPrefix("salesReports") { return salesReaders }
        if method == "GET" {
            if parts.last?.hasPrefix("customerReviews") == true { return reviewReaders }
            if resource.hasPrefix("analyticsReport") || parts.last?.hasPrefix("analyticsReportRequests") == true { return reportReaders }
            return managers
        }
        if method == "POST", products.contains(String(resource)) { return productMakers }
        return writes.first { resource.hasPrefix($0.prefix) }?.roles ?? managers
    }

    /// Prices, availability, releases and what goes to App Review; also
    /// what a request not listed here is said to need.
    static let managers: [AppleRole] = [.accountHolder, .admin, .appManager]
    /// Store pages, events, nominations, product pages, tests and offers.
    static let editors: [AppleRole] = [.accountHolder, .admin, .appManager, .marketing]
    /// "Respond to reviews".
    static let replyWriters: [AppleRole] = [.accountHolder, .admin, .customerSupport]
    static let reviewReaders: [AppleRole] = [.accountHolder, .admin, .appManager, .customerSupport, .developer, .marketing]
    static let productMakers: [AppleRole] = [.accountHolder, .admin, .appManager, .developer, .marketing]
    /// "Downloading Analytics Reports": reading them. Only Admin asks for them.
    static let reportReaders: [AppleRole] = [.admin, .finance, .sales]
    static let salesReaders: [AppleRole] = [.admin, .finance, .sales]

    /// What "Create an in-app purchase" and "Create a subscription" make.
    private static let products: Set<String> = ["subscriptions", "subscriptionGroups", "inAppPurchases", "promotedPurchases"]

    /// Resource names by their start, the longer ones first.
    private static let writes: [(prefix: String, roles: [AppleRole])] = [
        ("customerReviewResponses", replyWriters),
        ("analyticsReportRequests", [.admin]),
        ("accessibilityDeclarations", editors + [.finance]),
        ("appStoreVersionReleaseRequests", managers),
        ("appStoreVersionPhasedReleases", managers),
        ("appStoreVersion", editors),
        ("appStoreReviewDetails", editors),
        ("appInfo", editors),
        ("ageRatingDeclarations", editors),
        ("appCustomProductPage", editors),
        ("appScreenshot", editors),
        ("appPreview", editors),
        ("appEvent", editors),
        ("appAssetLibrary", editors),
        ("nominations", editors),
        ("subscriptionIntroductoryOffers", editors),
        ("subscriptionPromotionalOffers", editors),
        ("subscriptionOfferCode", editors),
        ("inAppPurchaseOfferCode", editors),
        ("winBackOffers", editors),
        ("retention", editors),
        ("apps", editors),
    ]
}
