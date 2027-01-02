//
//  AppleWait.swift
//  Atlas
//

import Foundation

/// Apple asked for fewer requests and a section's answer waits for it
/// (README-DS §35): until when, and how sure Atlas is of that. A short one
/// is told in words ("in about a minute"), a long one by the time.
struct AppleWait: Hashable, Identifiable, Sendable {
    /// Longer than this, the page says the hour instead of the minutes.
    static let longestShort: TimeInterval = 2 * 60
    /// Until this much is left, a short wait says "about 2 minutes".
    private static let aboutAMinute: TimeInterval = 90

    /// When the wait began. It stays when Apple refuses again at its end,
    /// so it's still the same wait.
    private(set) var startedAt: Date
    let until: Date
    /// Apple didn't say when: the hour it counts is a rolling one, so the
    /// end is worked out from its counts ("around 15:10").
    let isEstimate: Bool
    /// It's the same wait for as long as it goes on.
    var id: Date { startedAt }

    /// Told by the time. Decided when the end is known, so the last minutes
    /// of an hour don't turn into words.
    let isLong: Bool
    /// What a short wait says is left: 1 or 2 minutes.
    private(set) var minutes: Int

    /// A wait whose end is known at `date`.
    init(from date: Date, until: Date, isEstimate: Bool = false) {
        startedAt = date
        self.until = until
        self.isEstimate = isEstimate
        isLong = until.timeIntervalSince(date) > Self.longestShort
        minutes = Self.minutes(from: date, to: until)
    }

    /// The same wait as it reads at `date`.
    func told(at date: Date) -> AppleWait {
        var wait = self
        wait.minutes = Self.minutes(from: date, to: until)
        return wait
    }

    /// This wait as what's left of one that began at `date`.
    func going(since date: Date) -> AppleWait {
        var wait = self
        wait.startedAt = date
        return wait
    }

    /// When "about 2 minutes" turns into "about a minute"; nil once it did,
    /// and for a wait told by the time.
    var nextChange: Date? {
        isLong || minutes == 1 ? nil : until.addingTimeInterval(-Self.aboutAMinute)
    }

    private static func minutes(from date: Date, to end: Date) -> Int {
        end.timeIntervalSince(date) > aboutAMinute ? 2 : 1
    }
}
