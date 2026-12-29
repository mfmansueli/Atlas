//
//  RateLimitReadings.swift
//  Atlas
//

import Foundation

/// What App Store Connect's answers said of the hour's quota. It counts
/// app information (`appInfos`, `appInfoLocalizations`) apart from the
/// rest, and each answer carries only its own count: with the last one
/// shown, a push of subtitles and descriptions jumped between 32 and 352.
/// Each count is kept, and the fullest is the one that says how much is
/// left.
struct RateLimitReadings: Sendable {
    /// How long a reading says anything: the quota is per rolling hour.
    static let lifetime: TimeInterval = 60 * 60
    /// Several requests go at once and their answers cross: a lower count
    /// this soon after a higher one is an older answer.
    static let crossing: TimeInterval = 60

    private struct Reading {
        var rateLimit: AppStoreConnectRateLimit
        var date: Date
    }

    /// By the limit per minute that tells one count from the other.
    private var readings: [Int?: Reading] = [:]

    mutating func note(_ rateLimit: AppStoreConnectRateLimit, at date: Date) {
        if let kept = readings[rateLimit.minuteLimit], rateLimit.used < kept.rateLimit.used,
           date.timeIntervalSince(kept.date) < Self.crossing { return }
        readings[rateLimit.minuteLimit] = Reading(rateLimit: rateLimit, date: date)
    }

    /// The count closest to its limit; nil before the first reading and
    /// once they're all over an hour old.
    func fullest(at date: Date) -> AppStoreConnectRateLimit? {
        readings.values
            .filter { date.timeIntervalSince($0.date) < Self.lifetime }
            .map(\.rateLimit)
            .max { $0.fractionUsed < $1.fractionUsed }
    }
}
