//
//  SubscriptionPlanType.swift
//  Atlas
//

import Foundation

/// How a subscription is paid (`SubscriptionPlanType` in App Store
/// Connect's API): up front, `UPFRONT`, or a year paid monthly, `MONTHLY`,
/// for a subscription sold with one. Each plan has its own prices
/// (`planType`) and its own availability.
/// An offer names one as its `targetSubscriptionPlanType`; left out (nil),
/// it's for every plan. App Store Connect takes it when the offer is
/// created and doesn't let it change.
enum SubscriptionPlanType: String, CaseIterable, Codable, Hashable, Sendable {
    case upfront = "UPFRONT"
    case monthly = "MONTHLY"

    var title: String {
        switch self {
        case .upfront: String(localized: "All at once", comment: "kind:column")
        case .monthly: String(localized: "Monthly for 12 months", comment: "kind:label")
        }
    }

    /// "Every plan" for nil.
    static func title(of plan: SubscriptionPlanType?) -> String {
        plan?.title ?? String(localized: "Every plan")
    }

    /// The attribute's value in a resource's or a create's attributes.
    static let attribute = "targetSubscriptionPlanType"

    /// The plan an offer's attributes name; nil when they name none.
    init?(attributes: [String: Any]) {
        guard let value = (attributes[Self.attribute] as? String).flatMap(Self.init(rawValue:)) else { return nil }
        self = value
    }
}
