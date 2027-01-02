//
//  AppPriceScheduleRequestTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The body of `POST /v1/appPriceSchedules` for each way a price changes:
/// a wrong one changes real prices.
@Suite("Price schedule bodies · app")
struct AppPriceScheduleRequestTests {
    private let builder = AppPriceChangeBuilder(app: StoreApp(id: "app1", name: "Quiet Timer", bundleID: "dev.northpier.quiet"))
    private let date = Date(timeIntervalSince1970: 1_798_891_200) // 2027-01-02, noon GMT

    private func point(_ id: String, _ price: String) -> PricePoint {
        PricePoint(customerPrice: Decimal(string: price) ?? 0, proceeds: 0, appStoreConnectID: id)
    }

    private func price(_ territoryID: String, _ point: String, from start: String? = nil, until end: String? = nil) -> ManualPrice {
        ManualPrice(territoryID: territoryID, pricePointID: point, startDay: start, endDay: end)
    }

    private func current(_ prices: [ManualPrice], scheduled: [AppScheduledPrice] = []) -> AppPriceState {
        .set(AppCurrentPrice(
            scheduleID: "s1", baseTerritoryID: "USA", currencyCode: "USD", point: point("p1", "2.99"), manualPrices: prices, scheduled: scheduled
        ))
    }

    private func body(_ change: PendingChange?) throws -> PriceScheduleBody {
        try PriceScheduleBody(change?.requests.first)
    }

    @Test func aFirstPriceStartsNow() throws {
        let body = try body(builder.change(point: point("p2", "3.99"), in: .unitedStates, replacing: .notSet, at: date))
        #expect(body.lines == ["USA p2 now → open"])
        #expect(body.ownerID == "app1")
        #expect(body.baseTerritoryID == "USA")
        #expect(body.saysEveryDay)
        #expect(body.listedIDs == body.includedIDs)
    }

    /// The base has a price, every other country Apple's automatic one.
    @Test func aBaseWithAutomaticPricesFromADay() throws {
        let change = builder.change(
            point: point("p2", "3.99"), in: .unitedStates, from: "2027-02-01", replacing: current([price("USA", "p1")]), at: date
        )
        let body = try body(change)
        #expect(body.lines == ["USA p1 now → 2027-02-01", "USA p2 2027-02-01 → open"])
        #expect(body.listedIDs == ["${price-USA}", "${price-USA-2027-02-01}"])
        #expect(body.listedIDs == body.includedIDs)
        #expect(change.blockedReason == nil)
    }

    @Test func aPriceSetByHandElsewhereStays() throws {
        let state = current([price("USA", "p1"), price("BRA", "b1")])
        #expect(try body(builder.change(point: point("p2", "3.99"), in: .unitedStates, replacing: state, at: date)).lines == [
            "BRA b1 now → open", "USA p2 now → open",
        ])
    }

    /// $4.99 from March 1 is there already, and Japan's from April 1.
    @Test func aFutureChangeStaysUntilTheNewDay() throws {
        let state = current([
            price("USA", "p1", until: "2027-03-01"), price("USA", "p3", from: "2027-03-01"), price("JPN", "j1", from: "2027-04-01"),
        ])
        let later = builder.change(point: point("p2", "3.99"), in: .unitedStates, from: "2027-05-01", replacing: state, at: date)
        #expect(try body(later).lines == [
            "JPN j1 2027-04-01 → open", "USA p1 now → 2027-03-01", "USA p3 2027-03-01 → 2027-05-01", "USA p2 2027-05-01 → open",
        ])
        let sooner = builder.change(point: point("p2", "3.99"), in: .unitedStates, from: "2027-02-01", replacing: state, at: date)
        #expect(try body(sooner).lines == ["JPN j1 2027-04-01 → open", "USA p1 now → 2027-02-01", "USA p2 2027-02-01 → open"])
    }

    @Test func takingBackSendsTodaysPriceWithoutAnEnd() throws {
        let later = AppScheduledPrice(territoryID: "USA", currencyCode: "USD", point: point("p3", "4.99"), startDay: "2027-03-01")
        let state = current(
            [price("USA", "p1", until: "2027-03-01"), price("USA", "p3", from: "2027-03-01"), price("BRA", "b1")], scheduled: [later]
        )
        let change = try #require(state.current.flatMap { builder.keepingToday(in: "USA", of: $0, at: date) })
        #expect(try body(change).lines == ["BRA b1 now → open", "USA p1 now → open"])
        // Undo in History: the scheduled price again.
        #expect(try PriceScheduleBody(change.restoreRequests.first).lines == [
            "BRA b1 now → open", "USA p1 now → 2027-03-01", "USA p3 2027-03-01 → open",
        ])
        #expect(state.current.flatMap { builder.keepingToday(in: "BRA", of: $0, at: date) } == nil)
    }

    /// The old base follows the new one, as Apple works every price out
    /// from it.
    @Test func aNewBaseStartsWithTheWholeSchedule() throws {
        let brazil = AppTerritory(id: "BRA", currencyCode: "BRL")
        let state = current([price("USA", "p1"), price("JPN", "j1")])
        let body = try body(builder.change(point: point("b2", "14.90"), in: brazil, replacing: state, at: date))
        #expect(body.baseTerritoryID == "BRA")
        #expect(body.lines == ["BRA b2 now → open", "JPN j1 now → open"])
        #expect(!AppPriceChangeBuilder.canSchedule(in: "BRA", replacing: state))
        #expect(AppPriceChangeBuilder.canSchedule(in: "USA", replacing: state))
        #expect(!AppPriceChangeBuilder.canSchedule(in: "USA", replacing: .notSet))
    }
}
