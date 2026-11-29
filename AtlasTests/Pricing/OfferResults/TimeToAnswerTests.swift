//
//  TimeToAnswerTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@Suite("Offer results: time to an answer")
struct TimeToAnswerTests {
    @Test("0 of 24 at 8 downloads a week takes weeks, and names the traffic")
    func smallAppTakesWeeks() throws {
        let reading = OfferReading(after: OfferFraction(count: 0, total: 24))
        let time = try #require(TimeToAnswer.estimate(reading, downloadsPerWeek: 8))
        let weeks = try #require(time.weeks)
        #expect(weeks > 1)
        #expect(time.text.contains("to Fairly sure at today’s traffic (about 8 downloads a week)."))
    }

    @Test("More traffic is sooner")
    func moreTrafficIsSooner() throws {
        let reading = OfferReading(after: OfferFraction(count: 0, total: 24))
        let slow = try #require(TimeToAnswer.estimate(reading, downloadsPerWeek: 8)?.weeks)
        let fast = try #require(TimeToAnswer.estimate(reading, downloadsPerWeek: 400)?.weeks)
        #expect(fast < slow)
    }

    @Test("The week found is the first that's answered")
    func firstAnsweredWeek() throws {
        let reading = OfferReading(after: OfferFraction(count: 3, total: 60))
        let time = try #require(TimeToAnswer.estimate(reading, downloadsPerWeek: 50))
        let weeks = try #require(time.weeks)
        let rate = 3.0 / 60
        func answered(_ week: Int) -> Bool {
            let total = 60 + 50 * week
            return OfferReading(after: OfferFraction(count: Int((rate * Double(total)).rounded()), total: total)).isAnswered
        }
        #expect(answered(weeks))
        if weeks > 1 { #expect(!answered(weeks - 1)) }
    }

    @Test("Nothing to estimate: answered, no traffic, or no total")
    func nothingToEstimate() {
        let answered = OfferReading(after: OfferFraction(count: 412, total: 3120), before: OfferFraction(count: 304, total: 3100))
        #expect(TimeToAnswer.estimate(answered, downloadsPerWeek: 700) == nil)
        #expect(TimeToAnswer.estimate(OfferReading(after: OfferFraction(count: 0, total: 24)), downloadsPerWeek: 0) == nil)
        #expect(TimeToAnswer.estimate(OfferReading(after: OfferFraction(count: 0, total: 24)), downloadsPerWeek: nil) == nil)
        #expect(TimeToAnswer.estimate(OfferReading(after: .empty), downloadsPerWeek: 8) == nil)
    }

    @Test("Texts: one week, weeks, months, more than a year")
    func texts() {
        #expect(TimeToAnswer(weeks: 1, downloadsPerWeek: 1).text == "About 1 week to Fairly sure at today’s traffic (about 1 download a week).")
        #expect(TimeToAnswer(weeks: 6, downloadsPerWeek: 8).text == "About 6 weeks to Fairly sure at today’s traffic (about 8 downloads a week).")
        #expect(TimeToAnswer(weeks: 30, downloadsPerWeek: 8).text.hasPrefix("About 7 months"))
        #expect(TimeToAnswer(weeks: nil, downloadsPerWeek: 0.4).text
            == "More than a year to Fairly sure at today’s traffic (under 1 download a week).")
    }
}
