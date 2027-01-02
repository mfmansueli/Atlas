//
//  AppStoreConnectQuota.swift
//  Atlas
//

import Foundation
import Synchronization

/// The hourly quota App Store Connect reported, per API key, from the
/// `X-Rate-Limit` header of every read, and apart from it what was left of
/// the minute's limit app information has. Reading sections ahead in the
/// background asks both first, so it never spends what the person's own
/// work needs: it stops for the hour's and waits for the minute's.
final class AppStoreConnectQuota: Sendable {
    static let shared = AppStoreConnectQuota()

    private let readings = Mutex<[String: RateLimitReadings]>([:])
    /// When Apple said to come back, when it did.
    private let retries = Mutex<[String: Date]>([:])
    private let minutes = Mutex<[String: (count: AppStoreConnectMinuteCount, date: Date)]>([:])

    /// Notes what a response said about the key's quota; a missing or
    /// malformed header changes nothing.
    func record(header: String?, keyID: String, at date: Date) {
        if let rateLimit = AppStoreConnectRateLimit(header: header) {
            readings.withLock { $0[keyID, default: RateLimitReadings()].note(rateLimit, at: date) }
        }
        if let count = AppStoreConnectMinuteCount(AppStoreConnectRateLimitHeader(header)) {
            minutes.withLock { $0[keyID] = (count, date) }
        }
    }

    /// The key's quota by its fullest count; nil before its first read and
    /// once the readings are over an hour old.
    func rateLimit(keyID: String, now: Date = .now) -> AppStoreConnectRateLimit? {
        readings.withLock { $0[keyID]?.fullest(at: now) }
    }

    /// Apple refused a request and said after how many seconds to ask again.
    func noteRetry(after seconds: TimeInterval?, keyID: String, at date: Date) {
        retries.withLock { $0[keyID] = seconds.map { date.addingTimeInterval($0) } }
    }

    /// How long to wait now that the key's hour is used up: what Apple said,
    /// else worked out from when the hour's requests were made, else an
    /// hour. Never under a minute.
    func wait(keyID: String, now: Date = .now) -> AppleWait {
        let soonest = now.addingTimeInterval(RateLimitRefusals.shortWait)
        if let retry = retries.withLock({ $0[keyID] }), retry > now {
            return AppleWait(from: now, until: max(retry, soonest))
        }
        let room = readings.withLock { $0[keyID]?.roomAgain(at: now) }
        return AppleWait(from: now, until: max(room ?? now.addingTimeInterval(RateLimitReadings.lifetime), soonest), isEstimate: true)
    }

    /// What was left of the key's minute; nil once that minute is over.
    func minuteCount(keyID: String, now: Date = .now) -> AppStoreConnectMinuteCount? {
        minutes.withLock { minutes in
            guard let last = minutes[keyID], now.timeIntervalSince(last.date) < AppStoreConnectMinuteCount.lifetime else { return nil }
            return last.count
        }
    }
}
