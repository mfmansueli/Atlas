//
//  ManualPriceScheduleTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The prices set by hand in a price schedule, one country changed at a
/// time: App Store Connect replaces all of them, so none may get lost.
@Suite("Manual price schedules")
struct ManualPriceScheduleTests {
    private static let today = "2027-01-02"

    private func schedule(_ prices: [ManualPrice]) -> ManualPriceSchedule {
        ManualPriceSchedule(baseTerritoryID: "USA", prices: prices, today: Self.today)
    }

    private func price(_ territoryID: String, _ point: String, from start: String? = nil, until end: String? = nil) -> ManualPrice {
        ManualPrice(territoryID: territoryID, pricePointID: point, startDay: start, endDay: end)
    }

    @Test func pricesThatEndedLeaveAndTodaysHasNoStartDay() {
        let schedule = schedule([
            price("USA", "old", until: "2026-06-01"), price("USA", "p1", from: "2026-06-01", until: "2027-03-01"), price("USA", "p2", from: "2027-03-01"),
        ])
        #expect(schedule.prices == [price("USA", "p1", until: "2027-03-01"), price("USA", "p2", from: "2027-03-01")])
        #expect(schedule.current(in: "USA")?.pricePointID == "p1")
        #expect(schedule.later(in: "USA").map(\.pricePointID) == ["p2"])
        #expect(schedule.hasContinuousBase)
    }

    @Test func aPriceFromADayKeepsTodaysUntilThen() {
        var schedule = schedule([price("USA", "p1"), price("BRA", "b1")])
        schedule.set("p2", in: "USA", from: "2027-02-01")
        #expect(schedule.prices(in: "USA") == [price("USA", "p1", until: "2027-02-01"), price("USA", "p2", from: "2027-02-01")])
        #expect(schedule.prices(in: "BRA") == [price("BRA", "b1")])
        #expect(schedule.hasContinuousBase)
    }

    @Test func aNewPriceReplacesOnlyWhatIsntBeforeIt() {
        var schedule = schedule([
            price("USA", "p1", until: "2027-02-01"), price("USA", "p2", from: "2027-02-01", until: "2027-05-01"), price("USA", "p3", from: "2027-05-01"),
        ])
        schedule.set("p4", in: "USA", from: "2027-03-01")
        #expect(schedule.prices == [
            price("USA", "p1", until: "2027-02-01"), price("USA", "p2", from: "2027-02-01", until: "2027-03-01"), price("USA", "p4", from: "2027-03-01"),
        ])
        schedule.set("p5", in: "USA")
        #expect(schedule.prices == [price("USA", "p5")])
    }

    @Test func theSamePriceFromItsEndGoesOn() {
        var schedule = schedule([price("USA", "p1", until: "2027-02-01"), price("USA", "p2", from: "2027-02-01")])
        schedule.set("p1", in: "USA", from: "2027-02-01")
        #expect(schedule.prices == [price("USA", "p1")])
    }

    @Test func automaticFromADayEndsTheHandSetPrice() {
        var schedule = schedule([price("USA", "p1"), price("BRA", "b1")])
        schedule.useAutomatic(in: "BRA", from: "2027-02-01")
        #expect(schedule.prices(in: "BRA") == [price("BRA", "b1", until: "2027-02-01")])
        schedule.useAutomatic(in: "BRA")
        #expect(schedule.prices == [price("USA", "p1")])
    }

    @Test func takingBackKeepsTodaysPrice() {
        var schedule = schedule([price("USA", "p1", until: "2027-02-01"), price("USA", "p2", from: "2027-02-01"), price("JPN", "j1", from: "2027-02-01")])
        schedule.keepToday(in: "USA")
        #expect(schedule.prices(in: "USA") == [price("USA", "p1")])
        // Automatic today, so automatic it stays.
        schedule.keepToday(in: "JPN")
        #expect(schedule.prices(in: "JPN").isEmpty)
    }

    @Test func aPriceThatEndsByItselfKeepsItsEnd() {
        var schedule = schedule([price("USA", "p1"), price("BRA", "b1", until: "2027-02-01"), price("BRA", "b2", from: "2027-04-01")])
        schedule.keepToday(in: "BRA")
        #expect(schedule.prices(in: "BRA") == [price("BRA", "b1", until: "2027-02-01")])
    }

    @Test func theBaseNeedsAPriceAtAllTimes() {
        #expect(!schedule([price("USA", "p1", until: "2027-02-01")]).hasContinuousBase)
        #expect(!schedule([price("USA", "p1", until: "2027-02-01"), price("USA", "p2", from: "2027-03-01")]).hasContinuousBase)
        #expect(!schedule([price("USA", "p1", from: "2027-03-01")]).hasContinuousBase)
        #expect(!schedule([price("BRA", "b1")]).hasContinuousBase)
    }
}
