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
        // `PromotedOrderWrite`'s: an app's own path otherwise.
        if path[1] == "apps", path.last == PromotedPurchaseCreate.type {
            return String(localized: "Order", comment: "kind:progress-step · promoted purchases")
        }
        // `LicenseAgreementRemoval`'s: an app's own path otherwise.
        if path[1] == "apps", path.last == LicenseAgreementRemoval.relationship { return licenseAgreement }
        return titles[path[1]] ?? (path[1].hasSuffix("Localizations") ? texts : details)
    }

    private static let details = String(localized: "Details", comment: "kind:button")
    private static let licenseAgreement = String(localized: "License agreement", comment: "kind:section-title · App Information, General")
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
        let offerCode = String(localized: "Offer code", comment: "kind:section-title")
        let codes = String(localized: "Codes", comment: "kind:section-title")
        let picture = String(localized: "Picture", comment: "kind:progress-step · a promoted purchase")
        return [
            "subscriptions": String(localized: "Subscription", comment: "kind:label · a kind of product"),
            "inAppPurchases": String(localized: "In-app purchase", comment: "kind:progress-step"),
            "subscriptionGroupLocalizations": String(localized: "Group name", comment: "kind:section-title"),
            "subscriptionPlanAvailabilities": availability,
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
            ReviewerFilePush.type: String(localized: "File for the reviewer", comment: "kind:label · Review & Push, a file attached for App Review"),
            LicenseAgreementWriteDocument.type: licenseAgreement,
            AppInformationChangeBuilder.encryptionDeclarationType: String(localized: "Encryption declaration"),
            EncryptionDocumentPush.type: String(localized: "Document", comment: "kind:progress-step · an encryption declaration's document"),
            "appEvents": String(localized: "Event", comment: "kind:section-title"),
            "appCustomProductPages": String(localized: "Product page", comment: "kind:column · Break It Down"),
            "retentionMessages": message,
            "retentionMessageVersions": message,
            "appAssetLibraryPlacements": String(localized: "Image", comment: "kind:section-title"),
            PromotedPurchaseCreate.type: String(localized: "Promotion", comment: "kind:progress-step · a promoted purchase"),
            PromotedPurchaseKind.subscription.imageType: picture,
            PromotedPurchaseKind.inAppPurchase.imageType: picture,
        ]
    }()
}
