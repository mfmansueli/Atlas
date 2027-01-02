//
//  AppStoreConnectRateLimit.swift
//  Atlas
//

import Foundation

/// App Store Connect's hourly request quota, read from the `X-Rate-Limit`
/// header most responses carry: `user-hour-lim:3600;user-hour-rem:3143;`.
struct AppStoreConnectRateLimit: Hashable, Sendable {
    var limit: Int
    var remaining: Int
    /// App information's requests also have a limit per minute
    /// (`user-minute-lim:150`), and an hourly count of their own
    /// (`RateLimitReadings`). Here it only tells that count from the
    /// other; what's left of the minute is `AppStoreConnectMinuteCount`.
    var minuteLimit: Int?

    static let defaultHourlyLimit = 3600

    var used: Int { max(0, limit - remaining) }

    /// Share of the hour's quota already used, 0…1.
    var fractionUsed: Double {
        limit > 0 ? min(1, Double(used) / Double(limit)) : 0
    }

    /// More than a quarter of the hour's quota is left: enough to read
    /// sections ahead in the background without eating into what the
    /// person's own reads and pushes need.
    var leavesRoomToReadAhead: Bool {
        remaining * 4 > limit
    }

    init(limit: Int, remaining: Int, minuteLimit: Int? = nil) {
        self.limit = limit
        self.remaining = remaining
        self.minuteLimit = minuteLimit
    }

    /// Parses the header value; nil when it's missing or malformed.
    init?(header: String?) {
        let header = AppStoreConnectRateLimitHeader(header)
        guard let limit = header.hourLimit, let remaining = header.hourRemaining else { return nil }
        self.init(limit: limit, remaining: remaining, minuteLimit: header.minuteLimit)
    }
}
