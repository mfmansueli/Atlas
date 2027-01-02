//
//  AppleWaitTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// How long a wait is, and how it reads as it goes (README-DS §35).
@Suite("Apple's wait")
struct AppleWaitTests {
    private let start = Date(timeIntervalSince1970: 1_798_000_000)

    @Test func upToTwoMinutesItsToldInWords() {
        #expect(!AppleWait(from: start, until: start + 60).isLong)
        #expect(!AppleWait(from: start, until: start + 120).isLong)
        #expect(AppleWait(from: start, until: start + 121).isLong)
    }

    @Test func aShortOneSaysOneOrTwoMinutes() {
        #expect(AppleWait(from: start, until: start + 30).minutes == 1)
        #expect(AppleWait(from: start, until: start + 90).minutes == 1)
        #expect(AppleWait(from: start, until: start + 100).minutes == 2)
    }

    @Test func twoMinutesTurnIntoOne() {
        let wait = AppleWait(from: start, until: start + 120)
        #expect(wait.nextChange == start + 30)
        #expect(wait.told(at: start + 30).minutes == 1)
        #expect(wait.told(at: start + 30).nextChange == nil)
    }

    /// The last minutes of an hour don't turn into words.
    @Test func aLongOneStaysLong() {
        let wait = AppleWait(from: start, until: start + 480)
        #expect(wait.told(at: start + 470).isLong)
        #expect(wait.nextChange == nil)
    }

    @Test func refusedAgainItsTheSameWait() {
        let again = AppleWait(from: start + 60, until: start + 120).going(since: start)
        #expect(again.id == start)
        #expect(again.until == start + 120)
    }
}
