//
//  StoreRatingPace.swift
//  Atlas
//

import Foundation

/// How fast Atlas asks itunes.apple.com, for every app together: ratings
/// (`StoreRatingLookup`) and words (`StoreSearchLookup`) take turns here.
/// Apple allows "approximately 20 calls per minute", and refuses with 403
/// after that. What doesn't fit in this minute is asked later.
/// https://developer.apple.com/library/archive/documentation/AudioVideo/Conceptual/iTuneSearchAPI/Searching.html
actor StoreRatingPace {
    static let shared = StoreRatingPace()

    /// Under Apple's 20, which it calls approximate.
    static let perMinute = 18
    static let minute: TimeInterval = 60

    private var asked: [Date] = []
    private var refusedAt: Date?

    /// Waits until there's room again; false when the wait was canceled.
    static func nextMinute() async -> Bool {
        await (try? Task.sleep(for: .seconds(minute + 5))) != nil
    }

    /// Whether one more request may go at `date`; counts it if so.
    func take(at date: Date) -> Bool {
        guard !isRefused(at: date) else { return false }
        asked.removeAll { date.timeIntervalSince($0) >= Self.minute || $0 > date }
        guard asked.count < Self.perMinute else { return false }
        asked.append(date)
        return true
    }

    /// Whether Apple refused in the minute before `date`: it asked for a
    /// pause, which isn't the same as this minute being full.
    func isRefused(at date: Date) -> Bool {
        guard let refusedAt else { return false }
        return date >= refusedAt && date.timeIntervalSince(refusedAt) < Self.minute
    }

    /// Apple refused: nothing is asked for a minute.
    func refused(at date: Date) {
        refusedAt = date
    }
}
