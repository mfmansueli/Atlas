//
//  PriceTestReturnTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// A price test's way back: kept with the test, added to Review & Push once
/// the test price has started everywhere, and brought back when it's lost.
@MainActor
@Suite("Price test return")
struct PriceTestReturnTests {
    private typealias Fixtures = PriceTestFixtures
    private let queue = ChangeQueue()
    private let store = PriceTestStore()
    private let returnID = "pricetest.return.pt-1"
    /// The test starts on November 17: midnight GMT, plus the half day until
    /// the last country's day begins.
    private let startsEverywhere = PricingSampleData.date("2026-11-17").addingTimeInterval(12 * 3600)

    private var offer: PriceTestReturnOffer { PriceTestReturnOffer(queue: queue, store: store) }

    private func keep(_ test: PriceTest) {
        store.update("app") { $0.replace(test) }
    }

    private var kept: PriceTest? { store.book(for: "app").test(id: "pt-1") }

    // MARK: - Offer

    @Test func itWaitsUntilTheTestPriceHasStartedEverywhere() {
        keep(Fixtures.test())
        #expect(offer.run(appID: "app", at: startsEverywhere.addingTimeInterval(-60)).isEmpty)
        #expect(queue.changes.isEmpty)

        #expect(offer.run(appID: "app", at: startsEverywhere).map(\.id) == ["pt-1"])
        #expect(queue.change(id: returnID) != nil)
        #expect(kept?.wayBack == .offered(day: startsEverywhere))
    }

    @Test func itsOfferedOnce() {
        keep(Fixtures.test())
        offer.run(appID: "app", at: startsEverywhere)
        queue.discard(id: returnID)

        #expect(offer.run(appID: "app", at: startsEverywhere.addingTimeInterval(3600)).isEmpty)
        #expect(queue.changes.isEmpty)
        #expect(kept.map { PriceTestReturnStatus(of: $0, in: queue) } == .missing)
    }

    @Test func aDiscardedReturnCanBeAddedAgain() throws {
        keep(Fixtures.test(wayBack: .offered(day: startsEverywhere)))
        try offer.add(#require(kept), appID: "app", at: Fixtures.today)
        #expect(queue.change(id: returnID) != nil)
        #expect(kept.map { PriceTestReturnStatus(of: $0, in: queue) } == .inReview)
    }

    /// An earlier Atlas pushed the old prices with the start.
    @Test func aTestFromAnEarlierAtlasNeedsNone() {
        keep(Fixtures.test(wayBack: nil))
        #expect(offer.run(appID: "app", at: Fixtures.today).isEmpty)
        #expect(kept.map { PriceTestReturnStatus(of: $0, in: queue) } == .scheduled)
    }

    @Test func aTestThatsEndingNeedsNone() {
        let test = Fixtures.test()
        keep(test)
        queue.upsert(PriceTestChanges.end(test, ending: PriceTestEnding(testID: test.id), pricePointID: nil, appID: "app"))
        #expect(offer.run(appID: "app", at: Fixtures.today).isEmpty)
    }

    /// End Test takes the return out of Review & Push; should the person
    /// change their mind, the next pass offers it again.
    @Test func removingItLeavesTheTestWaiting() {
        keep(Fixtures.test())
        offer.run(appID: "app", at: startsEverywhere)
        offer.remove("pt-1", appID: "app")
        #expect(queue.changes.isEmpty)
        #expect(kept?.wayBack == .waiting)
    }

    /// Closing Atlas keeps where it was.
    @Test func theWayBackIsKeptOnDisk() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "atlas-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        PriceTestStore(directory: directory).update("app") { $0.replace(Fixtures.test(wayBack: .offered(day: Fixtures.today))) }
        let reopened = try #require(PriceTestStore(directory: directory).book(for: "app").test(id: "pt-1"))
        #expect(reopened.wayBack == .offered(day: Fixtures.today))
    }

    // MARK: - Pushes

    private func pushed(_ change: PendingChange, on date: Date, source: ChangeSource = .you) -> PushRecord {
        var change = change
        change.source = source
        return PushRecord(date: date, appID: "app", appName: "Lumen Journal", title: "Pricing", pushed: [change])
    }

    /// Apple starts it the day after the push: that's day 1.
    @Test func aPushedStartCountsFromTheDayApplesNames() throws {
        let test = Fixtures.test(state: .queued, startedOn: nil, wayBack: .waiting)
        keep(test)
        let made = Fixtures.scheduled("pp-test-DEU", in: "DEU", from: "2026-11-26")
        let change = SubscriptionPriceOutcome(made: ["DEU": made]).applied(to: PriceTestChanges.start(test, appID: "app", source: .you))
        store.record(push: pushed(change, on: Fixtures.today))

        let started = try #require(kept)
        #expect(started.state == .running)
        #expect(started.startedOn == PricingSampleData.date("2026-11-26"))
        #expect(started.phase(on: Fixtures.today) == .starting(day: PricingSampleData.date("2026-11-26")))
        #expect(started.countries.first?.scheduled == made)
        #expect(started.wayBack == .waiting)
        #expect(started.returnDay == "2026-12-24")
    }

    @Test func aPushedReturnSetsWhenTheTestIsOver() throws {
        let test = Fixtures.test(wayBack: .offered(day: Fixtures.today))
        keep(test)
        store.record(push: pushed(PriceTestChanges.comeBack(test, appID: "app"), on: Fixtures.today))

        let done = try #require(kept)
        #expect(done.wayBack == .scheduled(day: PricingSampleData.date("2026-12-15")))
        #expect(done.holdsPrices(on: PricingSampleData.date("2026-12-14")))
        #expect(!done.holdsPrices(on: PricingSampleData.date("2026-12-15")))
    }

    /// Without the second push the test price stays, and so does the hold on
    /// its countries.
    @Test func withoutTheReturnTheRegionStaysTaken() {
        let test = Fixtures.test(wayBack: .offered(day: Fixtures.today))
        #expect(test.returnsOn == nil)
        #expect(test.isActive(on: PricingSampleData.date("2027-03-01")))
    }

    @Test func undoingTheReturnMakesItMissing() {
        let test = Fixtures.test(wayBack: .scheduled(day: PricingSampleData.date("2026-12-15")))
        keep(test)
        store.record(push: pushed(PriceTestChanges.comeBack(test, appID: "app"), on: Fixtures.today, source: .restore))
        #expect(kept?.wayBack == .offered(day: Fixtures.today))
    }

    @Test func undoingTheStartEndsTheTest() {
        let test = Fixtures.test()
        keep(test)
        store.record(push: pushed(PriceTestChanges.start(test, appID: "app", source: .you), on: Fixtures.today, source: .restore))
        #expect(kept?.state == .endedEarly)
    }

    // MARK: - The model

    /// It needs the person, so it counts apart from the AI's suggestions.
    @Test func aLostReturnCountsInTheSidebar() {
        keep(Fixtures.test(wayBack: .offered(day: Fixtures.today)))
        let model = PriceTestsModel(appID: "app", queue: queue, store: store)
        #expect(model.readyCount(on: Fixtures.today) == 0)
        #expect(SectionBadgeCounts.oldPricesMissing(appID: "app", changes: queue, tests: store) == 1)
        offer.run(appID: "app", at: Fixtures.today)
        if let kept { offer.add(kept, appID: "app", at: Fixtures.today) }
        #expect(SectionBadgeCounts.oldPricesMissing(appID: "app", changes: queue, tests: store) == 0)
    }

    @Test func countriesAreNotedUntilTheOldPricesAreBack() {
        keep(Fixtures.test(wayBack: .scheduled(day: PricingSampleData.date("2026-12-15"))))
        let model = PriceTestsModel(appID: "app", queue: queue, store: store)
        let productID = SamplePricingCatalog.lumenAnnualID
        #expect(model.notes(productID: productID, on: Fixtures.today)["DEU"]?.returnsOn == PricingSampleData.date("2026-12-15"))
        #expect(model.notes(productID: productID, on: PricingSampleData.date("2026-12-16")).isEmpty)
    }
}
