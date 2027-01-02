//
//  PurchasePriceScheduleRequestTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The body of `POST /v1/inAppPurchasePriceSchedules` for each way a
/// country's price changes: a wrong one changes real prices.
@MainActor
@Suite("Price schedule bodies · in-app purchases")
struct PurchasePriceScheduleRequestTests {
    private let date = Date(timeIntervalSince1970: 1_798_891_200) // 2027-01-02, noon GMT
    private let lifetime = SamplePricingCatalog.lumenLifetimeID

    private func price(_ territoryID: String, _ point: String, from start: String? = nil, until end: String? = nil) -> ManualPrice {
        ManualPrice(territoryID: territoryID, pricePointID: point, startDay: start, endDay: end)
    }

    /// Lumen Lifetime with these prices set by hand.
    private func prices(_ manual: [ManualPrice], scheduled: [String: ScheduledPrice] = [:]) throws -> InAppPurchaseCountryPrices {
        let product = try #require(SamplePricingCatalog.catalog(for: DebugFixtures.AppID.lumen).product(id: lifetime))
        var sheet = SamplePriceSheets.sheet(for: product, commission: .smallBusiness, canReadSales: true)
        sheet.manualPrices = manual
        sheet.manualTerritoryIDs = ManualPriceSchedule(baseTerritoryID: "USA", prices: manual, today: "2027-01-02").currentTerritoryIDs
        sheet.scheduled = scheduled
        return InAppPurchaseCountryPrices(appID: DebugFixtures.AppID.lumen, product: product, sheet: sheet)
    }

    private func change(
        _ prices: InAppPurchaseCountryPrices, _ edits: [String: CountryPriceEdit], from startDay: String? = nil
    ) -> PendingChange? {
        prices.change(edits: edits, startDay: startDay, ladder: { prices.sheet.ladders[$0] }, source: .you, at: date)
    }

    /// A point under today's price there, and its ID.
    private func lower(_ prices: InAppPurchaseCountryPrices, _ territoryID: String) throws -> (edit: CountryPriceEdit, id: String) {
        let today = try #require(prices.sheet.prices[territoryID]?.current.customerPrice)
        let point = try #require(prices.sheet.ladders[territoryID]?.points.last { $0.customerPrice < today })
        return try (.price(point.customerPrice), #require(point.appStoreConnectID))
    }

    @Test func oneCountryByHand() throws {
        let prices = try prices([price("USA", "p1")])
        let brazil = try lower(prices, "BRA")
        let now = try PriceScheduleBody(change(prices, ["BRA": brazil.edit])?.requests.first)
        #expect(now.lines == ["BRA \(brazil.id) now → open", "USA p1 now → open"])
        #expect(now.baseTerritoryID == "USA")
        #expect(now.ownerID == lifetime)
        #expect(now.purchaseIDs == [lifetime])
        #expect(now.saysEveryDay)
        #expect(now.listedIDs == now.includedIDs)

        // Apple's automatic price applies until the day.
        let later = try PriceScheduleBody(change(prices, ["BRA": brazil.edit], from: "2027-02-01")?.requests.first)
        #expect(later.lines == ["BRA \(brazil.id) 2027-02-01 → open", "USA p1 now → open"])
    }

    @Test func aBaseWithAutomaticPricesFromADay() throws {
        let prices = try prices([price("USA", "p1")])
        let base = try lower(prices, "USA")
        let body = try PriceScheduleBody(change(prices, ["USA": base.edit], from: "2027-02-01")?.requests.first)
        #expect(body.lines == ["USA p1 now → 2027-02-01", "USA \(base.id) 2027-02-01 → open"])
    }

    @Test func aFutureChangeAlreadyScheduledStays() throws {
        let manual = [
            price("USA", "p1", until: "2027-03-01"), price("USA", "p2", from: "2027-03-01"), price("JPN", "j1"), price("IND", "i1", from: "2027-04-01"),
        ]
        let prices = try prices(manual)
        let brazil = try lower(prices, "BRA")
        let change = try #require(change(prices, ["BRA": brazil.edit, "JPN": .automatic], from: "2027-02-01"))
        #expect(try PriceScheduleBody(change.requests.first).lines == [
            "BRA \(brazil.id) 2027-02-01 → open", "IND i1 2027-04-01 → open", "JPN j1 now → 2027-02-01",
            "USA p1 now → 2027-03-01", "USA p2 2027-03-01 → open",
        ])
        #expect(InAppPurchaseCountryPrices.startDay(of: change) == "2027-02-01")
        #expect(change.blockedReason == nil)
        #expect(change.groupNote != nil)
    }

    @Test func takingBackSendsWhatPeoplePayToday() throws {
        let sample = try prices([price("USA", "p1")])
        let point = try #require(sample.sheet.ladders["JPN"]?.points.first)
        let manual = [price("USA", "p1"), price("JPN", "j1", until: "2027-03-01"), price("JPN", "j2", from: "2027-03-01"), price("BRA", "b1")]
        let prices = try prices(manual, scheduled: ["JPN": ScheduledPrice(startDay: "2027-03-01", point: point)])
        let change = try #require(change(prices, ["JPN": .today]))
        #expect(try PriceScheduleBody(change.requests.first).lines == ["BRA b1 now → open", "JPN j1 now → open", "USA p1 now → open"])
        #expect(try PriceScheduleBody(change.restoreRequests.first).lines == [
            "BRA b1 now → open", "JPN j1 now → 2027-03-01", "JPN j2 2027-03-01 → open", "USA p1 now → open",
        ])
        #expect(InAppPurchaseCountryPrices.edits(of: change) == ["JPN": .today])
    }

    @Test func anEditReadsBackFromTheQueuedChange() throws {
        let prices = try prices([price("USA", "p1"), price("JPN", "j1")])
        let brazil = try lower(prices, "BRA")
        let edits = ["BRA": brazil.edit, "JPN": .automatic]
        let change = try #require(change(prices, edits, from: "2027-02-01"))
        #expect(InAppPurchaseCountryPrices.edits(of: change) == edits)
        // Another day, with no price points at hand: the same prices.
        let moved = prices.change(edits: edits, startDay: nil, queued: change, ladder: { _ in nil }, source: .you, at: date)
        #expect(try PriceScheduleBody(moved?.requests.first).lines == ["BRA \(brazil.id) now → open", "USA p1 now → open"])
    }
}
#endif
