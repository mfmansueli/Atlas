//
//  WaysToPayAppChange.swift
//  Atlas
//

import Foundation

/// What an app's code needs before people see a way to pay (README-DS §26),
/// as a request to the assistant: Change the App… opens it.
struct WaysToPayAppChange: Hashable, Sendable {
    let way: WayToPay
    let product: PricingProduct

    func request(app: StoreApp) -> ChangeAppRequest {
        ChangeAppRequest(
            appID: app.id, appName: app.name, bundleID: app.bundleID, title: title, why: why, change: change,
            // The same way of the same subscription opens the change already
            // made, not a second one.
            findingID: way.changeID(subscriptionID: product.id)
        )
    }

    private var title: String {
        switch way {
        case .monthly: String(localized: "Show the monthly price for a year", comment: "kind:sheet-title · Change the App…")
        case .groups: String(localized: "Sell several seats in the app", comment: "kind:sheet-title · Change the App…")
        }
    }

    private var why: String {
        switch way {
        case .monthly:
            String(
                localized: "People see it only with an app built with the iOS 26.5 SDK or later, on iOS 26.4 or later.",
                comment: "kind:why · Change the App…"
            )
        case .groups:
            String(
                localized: "People buy extra seats inside the app. The App Store has no other place for it.", comment: "kind:why · Change the App…"
            )
        }
    }

    /// Apple's own names, for whoever writes the code.
    private var change: String {
        switch way {
        case .monthly:
            String(
                localized: "Show each entry of the subscription’s pricingTerms for \(product.productID), and buy the monthly one with .billingPlanType(.monthly). Needs Xcode 26.5 or later.",
                comment: "kind:description · Change the App…; Apple’s names stay as they are"
            )
        case .groups:
            String(
                localized: "Let people choose how many seats of \(product.productID) they buy, and pass the total with .seats(_:). Only where supportsMultiSeatPurchase is true. Needs Xcode 27.3 or later.",
                comment: "kind:description · Change the App…; Apple’s names stay as they are"
            )
        }
    }
}
