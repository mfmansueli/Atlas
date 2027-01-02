//
//  RateLimitPaceTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// When Apple's rolling hour has room again: an hour after the requests that
/// filled it.
@Suite("RateLimitPace")
struct RateLimitPaceTests {
    private let start = Date(timeIntervalSince1970: 1_798_000_000)

    @Test func theOldestRequestsLeaveFirst() {
        var pace = RateLimitPace()
        pace.note(200, at: start)
        pace.note(3400, at: start + 1800)
        // A twentieth of 3,600 is 180: the first 200 are enough.
        #expect(pace.roomAgain(limit: 3600, at: start + 2400) == start + 3600)
    }

    @Test func tooFewAtFirstWaitsForTheNext() {
        var pace = RateLimitPace()
        pace.note(20, at: start)
        pace.note(500, at: start + 600)
        #expect(pace.roomAgain(limit: 3600, at: start + 900) == start + 4200)
    }

    @Test func withTooFewKnownItCantTell() {
        var pace = RateLimitPace()
        #expect(pace.roomAgain(limit: 3600, at: start) == nil)
        pace.note(20, at: start)
        #expect(pace.roomAgain(limit: 3600, at: start) == nil)
    }

    @Test func anHourLaterTheyDontCount() {
        var pace = RateLimitPace()
        pace.note(3600, at: start)
        #expect(pace.roomAgain(limit: 3600, at: start + 3600) == nil)
    }
}
