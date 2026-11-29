//
//  PriorPriceChangeTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Whether an earlier change lifted starts: by rate, not raw counts, and
/// only a cut is held when it didn't.
@Suite("PriorPriceChange · lifted starts")
struct PriorPriceChangeTests {
    private func change(before: SalesSignal, after: SalesSignal, from previous: Decimal = 249, to new: Decimal? = nil) -> PriorPriceChange {
        PriorPriceChange(date: PricingSampleData.date("2026-07-14"), previousPrice: previous, before: before, after: after, newPrice: new)
    }

    @Test func moreStartsFromMoreVisitorsIsNoLift() {
        // 20 of 1,000 → 24 of 2,000: more starts, a lower rate.
        let busier = change(before: SalesSignal(pageViews: 1000, starts: 20), after: SalesSignal(pageViews: 2000, starts: 24))
        #expect(!busier.liftedStarts)
    }

    @Test func fewerStartsFromFewerVisitorsCanBeALift() {
        let quieter = change(before: SalesSignal(pageViews: 2000, starts: 20), after: SalesSignal(pageViews: 1000, starts: 18))
        #expect(quieter.liftedStarts)
    }

    @Test func ratesUseDownloadsWhereBothSidesHaveThem() {
        let lift = change(
            before: SalesSignal(pageViews: 1000, starts: 10, downloads: 200),
            after: SalesSignal(pageViews: 3000, starts: 12, downloads: 100)
        )
        #expect(lift.liftedStarts)
    }

    @Test func withoutVisitorsRawStartsDecide() {
        #expect(change(before: SalesSignal(pageViews: 0, starts: 3), after: SalesSignal(pageViews: 0, starts: 5)).liftedStarts)
    }

    @Test func onlyACutThatDidntLiftHolds() {
        let flat = (before: SalesSignal(pageViews: 1000, starts: 20), after: SalesSignal(pageViews: 1000, starts: 15))
        let cut = change(before: flat.before, after: flat.after, from: 249, to: 199)
        #expect(cut.wasCut(current: 199))
        #expect(cut.cutDidntLift(current: 199))
        let raise = change(before: flat.before, after: flat.after, from: 199, to: 249)
        #expect(!raise.wasCut(current: 249))
        #expect(!raise.cutDidntLift(current: 249))
    }

    @Test func withoutTheNewPriceTodaysStandsIn() {
        let flat = change(before: SalesSignal(pageViews: 1000, starts: 20), after: SalesSignal(pageViews: 1000, starts: 15), from: 249)
        #expect(flat.wasCut(current: 199))
        #expect(!flat.wasCut(current: 299))
    }

    @Test func theRecordKeepsTheNewPrice() throws {
        let date = PricingSampleData.date("2026-07-14")
        let record = PriceChangeRecord(
            productID: "p", territoryID: "MEX", date: date, oldPrice: 739, newPrice: 549, currencyCode: "MXN",
            origin: .pushed, recordedOn: date, before: SalesSignal(pageViews: 2050, starts: 16), after: SalesSignal(pageViews: 2100, starts: 22)
        )
        let prior = try #require(record.priorChange)
        #expect(prior.newPrice == 549)
        #expect(prior.liftedStarts)
    }
}
