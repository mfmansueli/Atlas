//
//  PromotedPurchaseKind.swift
//  Atlas
//

import Foundation

/// What a promoted purchase is, and what App Store Connect calls each part
/// of it: a subscription and an in-app purchase have their own versions and
/// pictures.
enum PromotedPurchaseKind: String, Codable, Hashable, Sendable, CaseIterable {
    case subscription
    case inAppPurchase

    /// `subscriptions` or `inAppPurchases`.
    var ownerType: String {
        switch self {
        case .subscription: "subscriptions"
        case .inAppPurchase: "inAppPurchases"
        }
    }

    /// The name `promotedPurchases` relates it by.
    var promotionRelationship: String {
        switch self {
        case .subscription: "subscription"
        case .inAppPurchase: "inAppPurchaseV2"
        }
    }

    /// `subscriptionVersions` or `inAppPurchaseVersions`: the picture and
    /// the texts App Review reads belong to a version.
    var versionType: String {
        switch self {
        case .subscription: "subscriptionVersions"
        case .inAppPurchase: "inAppPurchaseVersions"
        }
    }

    /// `subscriptionImages` or `inAppPurchaseImages`.
    var imageType: String {
        switch self {
        case .subscription: "subscriptionImages"
        case .inAppPurchase: "inAppPurchaseImages"
        }
    }

    /// Where a picture is reserved, committed and deleted.
    var imagesPath: String { "/v2/\(imageType)" }

    /// The purchase's own path, `/v1/subscriptions/123`.
    func ownerPath(id: String) -> String {
        switch self {
        case .subscription: "/v1/subscriptions/\(id)"
        case .inAppPurchase: "/v2/inAppPurchases/\(id)"
        }
    }

    init?(ownerType: String) {
        guard let kind = Self.allCases.first(where: { $0.ownerType == ownerType }) else { return nil }
        self = kind
    }
}
