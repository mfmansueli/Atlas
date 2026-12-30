//
//  WayToPay.swift
//  Atlas
//

import Foundation

/// The two ways to pay the tab sets up, a card each.
enum WayToPay: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case monthly
    case groups

    var id: String { rawValue }

    var title: String {
        switch self {
        case .monthly: String(localized: "Pay monthly, stay 12 months", comment: "kind:card-title")
        case .groups: String(localized: "Lower price for groups", comment: "kind:card-title")
        }
    }

    /// One change per way and subscription, so a new one replaces it.
    func changeID(subscriptionID: String) -> PendingChange.ID {
        "waysToPay.\(subscriptionID).\(rawValue)"
    }
}
