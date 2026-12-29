//
//  PriceStartDaysTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@MainActor
@Suite("PriceStartDays")
struct PriceStartDaysTests {
    private let today = Date(timeIntervalSince1970: 1_798_578_000)
    private let firstPrice = AppStoreConnectError.rejected(
        statusCode: 409, code: "STATE_ERROR", detail: "Initial price cannot be created again after subscription is approved."
    )
    private let tooEarly = AppStoreConnectError.rejected(
        statusCode: 409, code: "ENTITY_ERROR.ATTRIBUTE.INVALID", detail: "Invalid startDate=2026-12-30, must be on or after 2026-12-31"
    )

    @Test func aFirstPriceRefusalAsksForTomorrow() {
        #expect(PriceStartDays.next(after: firstPrice, tried: nil, today: today) == "2026-12-30")
        #expect(PriceStartDays.next(after: firstPrice, tried: "2026-12-30", today: today) == nil)
    }

    @Test func aDayTooEarlyMovesToTheOneAppleNames() {
        #expect(PriceStartDays.next(after: tooEarly, tried: "2026-12-30", today: today) == "2026-12-31")
        #expect(PriceStartDays.next(after: tooEarly, tried: "2026-12-31", today: today) == nil)
    }

    @Test(arguments: [
        AppStoreConnectError.rejected(statusCode: 409, code: "STATE_ERROR", detail: "Another thing."),
        AppStoreConnectError.rejected(statusCode: 409, code: "ENTITY_ERROR", detail: nil),
    ])
    func otherRefusalsAskForNoDay(refusal: AppStoreConnectError) {
        #expect(PriceStartDays.next(after: refusal, tried: nil, today: today) == nil)
        #expect(PriceStartDays.next(after: refusal, tried: "2026-12-30", today: today) == nil)
    }

    @Test func theLatestDayIsKeptPerSubscription() {
        let days = PriceStartDays()
        days.use("2026-12-31", for: "monthly")
        days.use("2026-12-30", for: "monthly")
        #expect(days.day(for: "monthly") == "2026-12-31")
        #expect(days.day(for: "yearly") == nil)
        days.reset()
        #expect(days.day(for: "monthly") == nil)
    }
}
