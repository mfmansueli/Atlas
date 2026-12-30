//
//  WaysToPayCardState.swift
//  Atlas
//

import Foundation

/// What a Ways to Pay card shows (README-DS §26).
enum WaysToPayCardState: Hashable, Sendable {
    case reading
    /// It couldn't be read: never shown as off.
    case unread(AppleErrorCopy)
    case off
    case editing
    /// A change waits in Review & Push.
    case notPushed(PendingChange)
    case live
    /// New prices are scheduled in App Store Connect ("2027-01-15").
    case scheduled(day: String)

    static func make(_ way: WayToPay, ways: WaysToPay, queued: PendingChange?, isEditing: Bool) -> Self {
        if isEditing { return .editing }
        if let queued { return .notPushed(queued) }
        switch way {
        case .monthly:
            switch ways.monthly {
            case let .unread(copy): return .unread(copy)
            case let .read(plan):
                guard plan.isOffered else { return .off }
                return plan.nextPrices.values.compactMap(\.startDay).min().map { .scheduled(day: $0) } ?? .live
            }
        case .groups:
            if let failure = ways.groupsFailure { return .unread(failure) }
            if let day = ways.scheduledGroups.values.compactMap(\.startDay).min() { return .scheduled(day: day) }
            return ways.hasGroupPrices ? .live : .off
        }
    }
}
