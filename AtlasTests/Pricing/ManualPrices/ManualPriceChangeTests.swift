//
//  ManualPriceChangeTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What a queued price schedule changes, put into the schedule App Store
/// Connect has when it's pushed.
@Suite("Manual price changes")
struct ManualPriceChangeTests {
    private static let today = "2027-01-02"

    private func schedule(_ prices: [ManualPrice], base: String = "USA", today: String = today) -> ManualPriceSchedule {
        ManualPriceSchedule(baseTerritoryID: base, prices: prices, today: today)
    }

    private func price(_ territoryID: String, _ point: String, from start: String? = nil, until end: String? = nil) -> ManualPrice {
        ManualPrice(territoryID: territoryID, pricePointID: point, startDay: start, endDay: end)
    }

    /// Brazil from February 1, with the U.S. and Japan set by hand.
    private var before: ManualPriceSchedule { schedule([price("USA", "p1"), price("JPN", "j1"), price("BRA", "b1")]) }
    private var change: ManualPriceChange {
        var after = before
        after.set("b2", in: "BRA", from: "2027-02-01")
        return ManualPriceChange(from: before, to: after, startDay: "2027-02-01")
    }

    @Test func onlyTheChangedCountryIsAnEdit() throws {
        #expect(change.edits.map(\.territoryID) == ["BRA"])
        #expect(ManualPriceChange(from: before, to: before).isEmpty)
        let data = try JSONEncoder().encode(change)
        #expect(try JSONDecoder().decode(ManualPriceChange.self, from: data) == change)
    }

    /// Somebody set India's price and Japan's next one since.
    @Test func whatWasSetElsewhereSinceStays() throws {
        let now = schedule([
            price("USA", "p1"), price("IND", "i1"), price("JPN", "j1", until: "2027-04-01"), price("JPN", "j2", from: "2027-04-01"), price("BRA", "b1"),
        ])
        let sent = try change.applied(to: now, today: Self.today)
        #expect(sent.prices(in: "IND") == now.prices(in: "IND"))
        #expect(sent.prices(in: "JPN") == now.prices(in: "JPN"))
        #expect(sent.prices(in: "BRA") == [price("BRA", "b1", until: "2027-02-01"), price("BRA", "b2", from: "2027-02-01")])
    }

    @Test func aCountrySomebodyChangedStopsIt() {
        let now = schedule([price("USA", "p1"), price("JPN", "j1"), price("BRA", "b9")])
        #expect(throws: PriceScheduleStop.countryChanged(territoryID: "BRA")) { try change.applied(to: now, today: Self.today) }
    }

    @Test func anotherBaseOrNoneStopsIt() {
        let now = schedule([price("DEU", "d1")], base: "DEU")
        #expect(throws: PriceScheduleStop.baseChanged) { try change.applied(to: now, today: Self.today) }
        #expect(throws: PriceScheduleStop.baseChanged) { try change.applied(to: nil, today: Self.today) }
    }

    /// The first push got there without an answer: the second is the same.
    @Test func aChangeThatIsThereAlreadyGoesAgain() throws {
        let once = try change.applied(to: before, today: Self.today)
        #expect(try change.applied(to: once, today: Self.today) == once)
    }

    @Test func aDayThatPassedStartsNow() throws {
        let day = "2027-02-03"
        let now = schedule([price("USA", "p1"), price("JPN", "j1"), price("BRA", "b1")], today: day)
        #expect(try change.applied(to: now, today: day).prices(in: "BRA") == [price("BRA", "b2")])
    }

    @Test func undoPutsTheCountryBackAndNothingElse() throws {
        var now = try change.applied(to: before, today: Self.today)
        now.set("i1", in: "IND")
        let back = try #require(change.reversed).applied(to: now, today: Self.today)
        #expect(back.prices(in: "BRA") == [price("BRA", "b1")])
        #expect(back.prices(in: "IND") == [price("IND", "i1")])
    }

    @Test func aFirstPriceCantBeUndone() {
        #expect(ManualPriceChange(from: nil, to: before).reversed == nil)
    }

    @Test func aBaseLeftWithoutAPriceStops() {
        var after = before
        after.useAutomatic(in: "USA", from: "2027-02-01")
        let change = ManualPriceChange(from: before, to: after)
        #expect(throws: PriceScheduleStop.noBasePrice(territoryID: "USA")) { try change.applied(to: before, today: Self.today) }
    }
}
