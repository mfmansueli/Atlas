//
//  WaysToPayDraft.swift
//  Atlas
//

import Foundation

/// What a queued change does to how people pay, kept with it so its card
/// shows it and Edit… opens it again (`PendingChange.waysToPay`).
enum WaysToPayDraft: Codable, Hashable, Sendable {
    case monthly(MonthlyPlanDraft)
    case stopMonthly
    /// Takes the later monthly prices away.
    case cancelMonthly
    case groups(GroupPricesDraft)
    /// Takes the later group prices away.
    case cancelGroups

    var way: WayToPay {
        switch self {
        case .monthly, .stopMonthly, .cancelMonthly: .monthly
        case .groups, .cancelGroups: .groups
        }
    }

    /// New prices for a later day: its card compares them with today's.
    var changesOnADay: Bool { (monthly?.startDay ?? groups?.startDay) != nil }

    var monthly: MonthlyPlanDraft? {
        if case let .monthly(draft) = self { return draft }
        return nil
    }

    var groups: GroupPricesDraft? {
        if case let .groups(draft) = self { return draft }
        return nil
    }
}
