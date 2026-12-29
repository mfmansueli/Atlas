//
//  AppStoreConnectQuota.swift
//  Atlas
//

import Foundation
import Synchronization

/// The hourly quota App Store Connect reported, per API key, from the
/// `X-Rate-Limit` header of every read. Reading sections ahead in the
/// background asks it first, so it never spends what the person's own
/// work needs.
final class AppStoreConnectQuota: Sendable {
    static let shared = AppStoreConnectQuota()

    private let readings = Mutex<[String: RateLimitReadings]>([:])

    /// Notes what a response said about the key's quota; a missing or
    /// malformed header changes nothing.
    func record(header: String?, keyID: String, at date: Date) {
        guard let rateLimit = AppStoreConnectRateLimit(header: header) else { return }
        readings.withLock { $0[keyID, default: RateLimitReadings()].note(rateLimit, at: date) }
    }

    /// The key's quota by its fullest count; nil before its first read and
    /// once the readings are over an hour old.
    func rateLimit(keyID: String, now: Date = .now) -> AppStoreConnectRateLimit? {
        readings.withLock { $0[keyID]?.fullest(at: now) }
    }
}
