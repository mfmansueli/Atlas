//
//  RateLimitReadingsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@Suite("RateLimitReadings")
struct RateLimitReadingsTests {
    private let start = Date(timeIntervalSince1970: 1_000_000)
    /// Texts, prices and the rest.
    private let main = AppStoreConnectRateLimit(limit: 3600, remaining: 3248)
    /// App information's own count.
    private let information = AppStoreConnectRateLimit(limit: 3600, remaining: 3568, minuteLimit: 150)

    @Test func twoCountsNeverMakeTheNumberJump() {
        var readings = RateLimitReadings()
        for second in 0..<10 {
            readings.note(second.isMultiple(of: 2) ? main : information, at: start + Double(second))
            #expect(readings.fullest(at: start + Double(second))?.used == 352)
        }
    }

    @Test func theFullerCountIsTheOneThatSays() {
        var readings = RateLimitReadings()
        readings.note(main, at: start)
        readings.note(AppStoreConnectRateLimit(limit: 3600, remaining: 100, minuteLimit: 150), at: start)
        #expect(readings.fullest(at: start)?.remaining == 100)
    }

    @Test func anAnswerThatArrivesLateDoesntGoBack() {
        var readings = RateLimitReadings()
        readings.note(AppStoreConnectRateLimit(limit: 3600, remaining: 3000), at: start)
        readings.note(AppStoreConnectRateLimit(limit: 3600, remaining: 3004), at: start + 1)
        #expect(readings.fullest(at: start + 1)?.remaining == 3000)
    }

    /// The hour rolls: what was used an hour ago comes back.
    @Test func theCountGoesDownOnceTheHourRolls() {
        var readings = RateLimitReadings()
        readings.note(AppStoreConnectRateLimit(limit: 3600, remaining: 1000), at: start)
        readings.note(AppStoreConnectRateLimit(limit: 3600, remaining: 2500), at: start + RateLimitReadings.crossing)
        #expect(readings.fullest(at: start + RateLimitReadings.crossing)?.remaining == 2500)
    }

    @Test func aReadingSaysNothingAfterAnHour() {
        var readings = RateLimitReadings()
        readings.note(main, at: start)
        readings.note(information, at: start + 60)
        #expect(readings.fullest(at: start + RateLimitReadings.lifetime)?.used == 32)
        #expect(readings.fullest(at: start + RateLimitReadings.lifetime + 60) == nil)
    }
}
