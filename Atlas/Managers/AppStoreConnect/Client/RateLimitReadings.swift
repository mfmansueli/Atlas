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
        var pace = RateLimitPace()
    }

    /// By the limit per minute that tells one count from the other.
    private var readings: [Int?: Reading] = [:]

    mutating func note(_ rateLimit: AppStoreConnectRateLimit, at date: Date) {
        let kept = readings[rateLimit.minuteLimit]
        var reading = Reading(rateLimit: rateLimit, date: date, pace: kept?.pace ?? RateLimitPace())
        if let kept, rateLimit.used < kept.rateLimit.used, date.timeIntervalSince(kept.date) < Self.crossing {
            reading.rateLimit = kept.rateLimit
            reading.date = kept.date
            reading.pace.note(1, at: date)
        } else {
            // What the count went up since, whoever asked: other tools with
            // the same key count too. Older ones leaving it at the same
            // time hide some.
            let isFollowed = kept.map { date.timeIntervalSince($0.date) < Self.lifetime } ?? false
            reading.pace.note(max(1, rateLimit.used - (isFollowed ? kept?.rateLimit.used ?? 0 : 0)), at: date)
        }
        readings[rateLimit.minuteLimit] = reading
    }

    /// The count closest to its limit; nil before the first reading and
    /// once they're all over an hour old.
    func fullest(at date: Date) -> AppStoreConnectRateLimit? {
        fullestReading(at: date)?.rateLimit
    }

    /// When the fullest count has room again; nil when it can't be told.
    func roomAgain(at date: Date) -> Date? {
        fullestReading(at: date).flatMap { $0.pace.roomAgain(limit: $0.rateLimit.limit, at: date) }
    }

    private func fullestReading(at date: Date) -> Reading? {
        readings.values
            .filter { date.timeIntervalSince($0.date) < Self.lifetime }
            .max { $0.rateLimit.fractionUsed < $1.rateLimit.fractionUsed }
    }
}
