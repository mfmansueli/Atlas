//
//  PromotedPurchaseOwner.swift
//  Atlas
//

import Foundation

/// The purchase a promotion shows: a subscription or an in-app purchase.
struct PromotedPurchaseOwner: Codable, Hashable, Sendable {
    var kind: PromotedPurchaseKind
    /// App Store Connect's ID for it.
    var id: String

    init(kind: PromotedPurchaseKind, id: String) {
        self.kind = kind
        self.id = id
    }

    /// Pricing's product.
    init(product: PricingProduct) {
        self.init(kind: product.isInAppPurchase ? .inAppPurchase : .subscription, id: product.id)
    }

    /// `subscriptions/123`, as a queued change and a push name it.
    var key: String { "\(kind.ownerType)/\(id)" }

    init?(key: String) {
        let parts = key.split(separator: "/", maxSplits: 1).map(String.init)
        guard parts.count == 2, !parts[1].isEmpty, let kind = PromotedPurchaseKind(ownerType: parts[0]) else { return nil }
        self.init(kind: kind, id: parts[1])
    }

    /// `GET` its versions with their pictures and texts.
    var versionsPath: String {
        "\(kind.ownerPath(id: id))/versions?include=image,images,localizations&limit=200&limit%5Bimages%5D=50&limit%5Blocalizations%5D=50"
    }

    /// `GET` its promotion; not found when it has none.
    var promotionPath: String { "\(kind.ownerPath(id: id))/promotedPurchase" }
}
