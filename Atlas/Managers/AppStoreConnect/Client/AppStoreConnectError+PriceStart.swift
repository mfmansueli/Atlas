//
//  AppStoreConnectError+PriceStart.swift
//  Atlas
//

import Foundation

extension AppStoreConnectError {
    /// 409 `STATE_ERROR`, "Initial price cannot be created again after
    /// subscription is approved.": a price change needs a start day.
    var isFirstPriceRefusal: Bool {
        guard isStateError, case let .rejected(_, _, detail, _) = self else { return false }
        return detail?.localizedCaseInsensitiveContains("initial price") == true
    }

    /// Apple refused the `planType` of a price or an availability: the
    /// subscription has no plans, or the attribute isn't taken there.
    var isPlanTypeRefusal: Bool {
        let text: String? = switch self {
        case let .rejected(_, _, detail, _), let .server(400, _, detail, _): detail
        default: nil
        }
        return text?.localizedCaseInsensitiveContains("planType") == true
    }

    /// 409 or 422: Apple read the request and said no.
    var isRejected: Bool {
        if case .rejected = self { true } else { false }
    }

    /// The day in "Invalid startDate=2026-12-16, must be on or after
    /// 2026-12-17"; nil in any other refusal.
    var earliestStartDay: String? {
        guard case let .rejected(_, _, detail?, _) = self,
              let match = detail.firstMatch(of: #/must be on or after (\d{4}-\d{2}-\d{2})/#)
        else { return nil }
        return String(match.1)
    }
}
