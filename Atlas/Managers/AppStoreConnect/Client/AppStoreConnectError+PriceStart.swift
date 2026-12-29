//
//  AppStoreConnectError+PriceStart.swift
//  Atlas
//

import Foundation

extension AppStoreConnectError {
    /// 409 `STATE_ERROR`, "Initial price cannot be created again after
    /// subscription is approved.": a price change needs a start day.
    var isFirstPriceRefusal: Bool {
        guard isStateError, case let .rejected(_, _, detail) = self else { return false }
        return detail?.localizedCaseInsensitiveContains("initial price") == true
    }

    /// The day in "Invalid startDate=2026-12-16, must be on or after
    /// 2026-12-17"; nil in any other refusal.
    var earliestStartDay: String? {
        guard case let .rejected(_, _, detail?) = self,
              let match = detail.firstMatch(of: #/must be on or after (\d{4}-\d{2}-\d{2})/#)
        else { return nil }
        return String(match.1)
    }
}
