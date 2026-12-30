//
//  WaysToPayConfirmation.swift
//  Atlas
//

import Foundation

/// What Ways to Pay asks before it goes to Review & Push: it can't be
/// undone in part, or it touches people who pay today.
enum WaysToPayConfirmation: String, Identifiable, Hashable, Sendable {
    case stopMonthly
    case cancelMonthly
    case cancelGroups

    var id: String { rawValue }

    var title: String {
        switch self {
        case .stopMonthly: String(localized: "Stop offering monthly payments?", comment: "kind:sheet-title")
        case .cancelMonthly, .cancelGroups: String(localized: "Cancel the new prices?", comment: "kind:sheet-title")
        }
    }

    /// What happens, to whom and when. `day` is the new prices' day.
    func message(day: String?) -> String {
        switch self {
        case .stopMonthly:
            String(
                localized: "After you push, new people can’t choose it. People already paying monthly finish their 12 months.",
                comment: "kind:sheet-body"
            )
        case .cancelMonthly, .cancelGroups:
            String(
                localized: "Today’s prices stay after \(day.map(WaysToPayText.longDay) ?? ""). To set others, schedule new ones.",
                comment: "kind:sheet-body"
            )
        }
    }

    var actionTitle: String {
        switch self {
        case .stopMonthly: String(localized: "Stop Offering", comment: "kind:button")
        case .cancelMonthly, .cancelGroups: String(localized: "Cancel the Change", comment: "kind:button")
        }
    }

    /// The button that leaves everything as it is.
    var keepTitle: String {
        switch self {
        case .stopMonthly: String(localized: "Keep Offering It", comment: "kind:button")
        case .cancelMonthly, .cancelGroups: String(localized: "Keep the Change", comment: "kind:button")
        }
    }
}
