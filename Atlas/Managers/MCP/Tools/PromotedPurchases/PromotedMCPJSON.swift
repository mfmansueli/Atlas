//
//  PromotedMCPJSON.swift
//  Atlas
//

import Foundation

/// What the promoted purchase tools return.
@MainActor
enum PromotedMCPJSON {
    /// A promoted purchase, in the order people see it.
    static func row(_ owner: PromotedPurchaseOwner, position: Int?, in context: PromotedMCPContext) -> JSONValue {
        let product = context.product(for: owner)
        let status = context.state.status(of: owner)
        let history = context.state.content.history(of: owner)
        var row: [String: JSONValue] = [
            "name": .string(context.name(of: owner)),
            "productId": product.map { .string($0.productID) } ?? .null,
            "appStoreConnectId": .string(owner.id),
            "kind": .string(owner.kind.rawValue),
            "status": .string(name(of: status)),
            "means": .string(meaning(of: status)),
            "position": position.map { .int($0) } ?? .null,
        ]
        if let price = product?.basePriceText { row["price"] = .string(price) }
        if let queued = context.state.queued.pictures[owner] {
            row["picture"] = .string(queued.fileName)
            row["pictureWaitsInReviewAndPush"] = true
        } else if let picture = history.newestPicture {
            row["picture"] = .string(picture.fileName ?? "picture")
        }
        if let promotion = context.state.content.promotion(of: owner), !promotion.isVisibleForAllUsers { row["hiddenUntilTheAppShowsIt"] = true }
        return .object(row)
    }

    /// One of the app's purchases that isn't promoted, and whether Apple
    /// would take it.
    static func candidate(_ product: PricingProduct) -> JSONValue {
        var row: [String: JSONValue] = [
            "name": .string(product.name),
            "productId": .string(product.productID),
            "canPromote": .bool(product.canBePromoted),
        ]
        if let price = product.basePriceText { row["price"] = .string(price) }
        if !product.canBePromoted { row["why"] = "Apple hasn't approved it yet: submit it for review first." }
        if product.isConsumable { row["note"] = "A consumable shows on the app's page, not in App Store search." }
        return .object(row)
    }

    static func name(of status: PromotedPurchaseStatus) -> String {
        switch status {
        case .leaving: "leaving"
        case .notPushed: "notPushed"
        case .rejected: "rejected"
        case .needsPicture: "needsPicture"
        case .waitingForApp: "waitingForApp"
        case .readyToSubmit: "readyToSubmit"
        case .inReview: "inReview"
        case .approved: "approved"
        case .onAppStore: "onAppStore"
        }
    }

    private static func meaning(of status: PromotedPurchaseStatus) -> String {
        switch status {
        case .leaving: "It stops being promoted when the person pushes."
        case .notPushed: "It waits in Review & Push."
        case .rejected: "App Review rejected the picture. The API has no reason: ask the person for the message in App Store Connect."
        case .needsPicture: "It's promoted without a picture, so it doesn't show."
        case .waitingForApp: "The app's code can't finish a purchase made on the App Store yet (PurchaseIntent)."
        case .readyToSubmit: "The new picture is in App Store Connect and waits for the person to submit the purchase for review."
        case .inReview: "App Review is looking at the picture."
        case .approved: "The picture is approved; Apple can take a day to show it."
        case .onAppStore: "People can buy it on the App Store."
        }
    }

    static func support(_ state: PromotedAppSupportState) -> JSONValue {
        switch state {
        case .unknown: ["state": "unknown", "note": "Atlas hasn't seen the project's code. Look for PurchaseIntent.intents (iOS 16.4) or shouldAddStorePayment"]
        case .supported: ["state": "ready"]
        case .missing: ["state": "missing", "note": "The app has to handle PurchaseIntent.intents (StoreKit 2, iOS 16.4) and ship it in a build."]
        case .waitingForBuild: ["state": "waitingForBuild", "note": "The code is in the project; it needs a build on the App Store."]
        }
    }
}
