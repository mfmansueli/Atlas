//
//  RequestRateTrackerTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// "Requests this hour" on the push sheet.
@MainActor
@Suite("RequestRateTracker")
struct RequestRateTrackerTests {
    private final class Clock {
        var now = Date(timeIntervalSince1970: 1_000_000)
    }

    private let clock = Clock()

    private func tracker() -> RequestRateTracker {
        RequestRateTracker(now: { [clock] in clock.now })
    }

    /// A push of subtitles and descriptions answered 32 and 352 in turns.
    @Test func aPushOfTwoKindsShowsOneNumber() {
        let tracker = tracker()
        tracker.note(AppStoreConnectRateLimit(limit: 3600, remaining: 3248))
        tracker.note(AppStoreConnectRateLimit(limit: 3600, remaining: 3568, minuteLimit: 150))
        #expect(tracker.rateLimit.used == 352)
        tracker.note(AppStoreConnectRateLimit(limit: 3600, remaining: 3247))
        #expect(tracker.rateLimit.used == 353)
    }

    @Test func anHourLaterItCountsWhatThisMacSent() {
        let tracker = tracker()
        tracker.note(AppStoreConnectRateLimit(limit: 3600, remaining: 3000))
        clock.now += 3600 + 1
        tracker.note(nil)
        #expect(tracker.rateLimit.used == 1)
    }

    @Test func aUsedUpHourStaysUntilTheNextOne() {
        let tracker = tracker()
        tracker.note(AppStoreConnectRateLimit(limit: 3600, remaining: 0))
        // An answer sent before Apple said stop.
        tracker.note(AppStoreConnectRateLimit(limit: 3600, remaining: 2))
        #expect(tracker.rateLimit.remaining == 0)
        tracker.startNewHour()
        #expect(tracker.rateLimit.used == 0)
    }
}
