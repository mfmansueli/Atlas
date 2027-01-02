//
//  RateLimitPace.swift
//  Atlas
//

import Foundation

/// When the last hour's requests were made, by what Apple's count went up.
/// Apple counts a rolling hour and never says when it has room again
/// ("Identifying Rate Limits"): each request leaves the count an hour after
/// it was made, so the oldest ones say when.
struct RateLimitPace: Sendable {
    /// Room enough to go on: a twentieth of the limit, about 180 requests.
    private static let roomShare = 20
    /// Requests this close are noted together.
    private static let step: TimeInterval = 60

    private struct Entry {
        var firstAt: Date
        var lastAt: Date
        var count: Int
    }

    /// The oldest first.
    private var entries: [Entry] = []

    mutating func note(_ count: Int, at date: Date) {
        entries.removeAll { date.timeIntervalSince($0.lastAt) >= RateLimitReadings.lifetime }
        if let last = entries.last, date.timeIntervalSince(last.firstAt) < Self.step {
            entries[entries.count - 1].count += count
            entries[entries.count - 1].lastAt = max(last.lastAt, date)
        } else {
            entries.append(Entry(firstAt: date, lastAt: date, count: count))
        }
    }

    /// When enough of them are an hour old; nil when too few are known.
    func roomAgain(limit: Int, at date: Date) -> Date? {
        var left = max(1, limit / Self.roomShare)
        for entry in entries where date.timeIntervalSince(entry.lastAt) < RateLimitReadings.lifetime {
            left -= entry.count
            if left <= 0 { return entry.lastAt.addingTimeInterval(RateLimitReadings.lifetime) }
        }
        return nil
    }
}
