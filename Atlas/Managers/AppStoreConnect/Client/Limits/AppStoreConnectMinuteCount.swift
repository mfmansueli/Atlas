//
//  AppStoreConnectMinuteCount.swift
//  Atlas
//

import Foundation

/// How much of a minute's limit is left. Only app information has one
/// (`user-minute-lim:150`), and it says nothing of the hour's: it comes
/// back a minute later, so it's waited for and the hour's isn't.
struct AppStoreConnectMinuteCount: Hashable, Sendable {
    /// How long a count says anything.
    static let lifetime: TimeInterval = 60

    var limit: Int
    var remaining: Int

    /// More than a quarter of the minute is left: reading ahead goes on
    /// without taking what the person's own reads need.
    var leavesRoomToReadAhead: Bool { remaining * 4 > limit }

    init(limit: Int, remaining: Int) {
        self.limit = limit
        self.remaining = remaining
    }

    /// Nil for an answer that counts no minute.
    init?(_ header: AppStoreConnectRateLimitHeader) {
        guard let limit = header.minuteLimit, let remaining = header.minuteRemaining else { return nil }
        self.init(limit: limit, remaining: remaining)
    }
}
