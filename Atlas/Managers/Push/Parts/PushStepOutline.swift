//
//  PushStepOutline.swift
//  Atlas
//

import Foundation

/// One step of a change as its push row lists it: consecutive requests that
/// do the same ("Texts" in every language, "Prices" in every country) are
/// one step.
struct PushStepOutline: Hashable, Sendable {
    var title: String
    /// The change's requests it covers.
    var range: Range<Int>

    static func outline(of requests: [PushRequest]) -> [PushStepOutline] {
        requests.indices.reduce(into: []) { steps, index in
            let title = title(of: requests[index])
            if steps.last?.title == title {
                steps[steps.count - 1].range = steps[steps.count - 1].range.lowerBound..<index + 1
            } else {
                steps.append(PushStepOutline(title: title, range: index..<index + 1))
            }
        }
    }

    /// What a request does, from its path alone: rows are drawn often.
    static func title(of request: PushRequest) -> String {
        let path = request.path.split(separator: "/").map(String.init)
        guard path.count > 1 else { return details }
        // `IntroductoryOfferRemoval`'s own path.
        if path[1] == "subscriptions", path.last == "introductoryOffers" {
            return String(localized: "Old introductory offer", comment: "kind:progress-step")
        }
        return titles[path[1]] ?? (path[1].hasSuffix("Localizations") ? texts : details)
    }

    private static let details = String(localized: "Details", comment: "kind:button")
    private static let texts = String(localized: "Texts", comment: "kind:progress-step")

    /// `subscriptionAppStoreReviewScreenshots`, out of its path.
    private static func collection(of owner: PurchaseReviewScreenshotOwner) -> String {
        owner.collectionPath.split(separator: "/").last.map(String.init) ?? owner.collectionPath
    }

    private static let titles: [String: String] = {
        let availability = String(localized: "Availability", comment: "kind:section-title")
        let prices = String(localized: "Prices", comment: "kind:label")
        let message = String(localized: "Message", comment: "kind:progress-step")
        let reviewScreenshot = String(localized: "Review screenshot", comment: "kind:section-title")
        let submission = String(localized: "Review submission", comment: "kind:progress-step")
        let offerCode = String(localized: "Offer code", comment: "kind:section-title")
        let codes = String(localized: "Codes", comment: "kind:section-title")
        return [
            "subscriptions": String(localized: "Subscription", comment: "kind:label · a kind of product"),
            "inAppPurchases": String(localized: "In-app purchase", comment: "kind:progress-step"),
            "subscriptionGroupLocalizations": String(localized: "Group name", comment: "kind:section-title"),
            "subscriptionAvailabilities": availability,
            "inAppPurchaseAvailabilities": availability,
            "subscriptionPrices": prices,
            "inAppPurchasePriceSchedules": prices,
            "subscriptionIntroductoryOffers": String(localized: "Introductory offer", comment: "kind:section-title"),
            collection(of: .subscription): reviewScreenshot,
            collection(of: .inAppPurchase): reviewScreenshot,
            "subscriptionOfferCodes": offerCode,
            "inAppPurchaseOfferCodes": offerCode,
            "subscriptionOfferCodeCustomCodes": codes,
            "subscriptionOfferCodeOneTimeUseCodes": codes,
            "inAppPurchaseOfferCodeCustomCodes": codes,
            "inAppPurchaseOfferCodeOneTimeUseCodes": codes,
            "appEvents": String(localized: "Event", comment: "kind:section-title"),
            "appCustomProductPages": String(localized: "Product page", comment: "kind:column · Break It Down"),
            "retentionMessages": message,
            "retentionMessageVersions": message,
            "appAssetLibraryPlacements": String(localized: "Image", comment: "kind:section-title"),
            "reviewSubmissions": submission,
            "reviewSubmissionItems": submission,
        ]
    }()
}
