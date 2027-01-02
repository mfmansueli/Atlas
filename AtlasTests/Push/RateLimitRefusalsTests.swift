//
//  RateLimitRefusalsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// A 429 that passes in a minute, told from the hour being used up by
/// Apple's own count.
@Suite("Push · Apple's 429s")
struct RateLimitRefusalsTests {
    @Test func withRequestsLeftItWaitsAMinuteAFewTimes() {
        var refusals = RateLimitRefusals()
        let answers = (0..<5).map { _ in refusals.isShort(reported: 2900) }
        #expect(answers == [true, true, true, false, false])
    }

    @Test(arguments: [nil, 0])
    func withoutThemTheHourIsUsedUp(reported: Int?) {
        var refusals = RateLimitRefusals()
        let passes = refusals.isShort(reported: reported)
        #expect(!passes)
    }

    @MainActor
    @Test func onlyApplesCountSaysWhatIsLeft() {
        let now = Date(timeIntervalSince1970: 1_795_962_720)
        let rate = RequestRateTracker(now: { now })
        rate.note(nil)
        #expect(rate.reportedRemaining == nil, "Atlas's own count doesn't know the key's other users")
        rate.note(AppStoreConnectRateLimit(limit: 3600, remaining: 2900))
        #expect(rate.reportedRemaining == 2900)
    }
}
