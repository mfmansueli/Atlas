//
//  OfferResultChangesTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Which pushes Results reads, and from when each went live.
@MainActor
@Suite("Offer results: the changes read")
struct OfferResultChangesTests {
    private let appID = DebugFixtures.AppID.lumen
    private let today = PricingSampleData.date("2026-11-29")
    private var catalog: PricingCatalog { SamplePricingCatalog.catalog(for: appID) }
    private var builder: IntroductoryOfferChangeBuilder { IntroductoryOfferChangeBuilder(app: DebugFixtures.lumen) }
    private var week: NewIntroductoryOffer { NewIntroductoryOffer(mode: .freeTrial, duration: .oneWeek) }

    private func annual() throws -> PricingProduct {
        try #require(catalog.product(id: SamplePricingCatalog.lumenAnnualID))
    }

    private func record(_ changes: [PendingChange], on day: String) -> PushRecord {
        PushRecord(date: PricingSampleData.date(day).addingTimeInterval(17 * 3600), appID: appID, appName: "Lumen Journal", title: "Push", pushed: changes)
    }

    private func make(_ records: [PushRecord], queued: [PendingChange] = []) -> [OfferResultChange] {
        OfferResultChanges.make(appID: appID, catalog: catalog, records: records, queued: queued, today: today)
    }

    @Test("A created offer has no offer before, and is live the day after the push")
    func createdOffer() throws {
        let change = try builder.change(for: week, subscription: annual())
        let read = try #require(make([record([change], on: "2026-11-05")]).first)
        #expect(read.kind == .introductoryOffer)
        #expect(!read.hadOfferBefore)
        #expect(read.hasOfferAfter)
        #expect(read.product?.id == SamplePricingCatalog.lumenAnnualID)
        #expect(read.windows?.firstAfter == AnalyticsDay(PricingSampleData.date("2026-11-06")))
        #expect(try read.title.hasPrefix(annual().name))
    }

    @Test("A replaced offer compares with the one before")
    func replacedOffer() throws {
        let change = try builder.change(for: NewIntroductoryOffer(mode: .freeTrial, duration: .threeDays), subscription: annual(), replacing: week.summary)
        let read = try #require(make([record([change], on: "2026-10-11")]).first)
        #expect(read.hadOfferBefore)
        #expect(read.hasOfferAfter)
        #expect(read.title.contains("→"))
    }

    @Test("An offer that ends is live from the day after its last day")
    func endedOffer() throws {
        let lastDay = PricingSampleData.date("2026-11-20")
        let change = try builder.ending(week.summary, on: lastDay, subscription: annual())
        let read = try #require(make([record([change], on: "2026-11-10")]).first)
        #expect(read.hadOfferBefore)
        #expect(!read.hasOfferAfter)
        #expect(read.isScheduled)
        #expect(read.windows?.firstAfter == AnalyticsDay(PricingSampleData.date("2026-11-21")))
    }

    @Test("A deleted offer is live after the push")
    func deletedOffer() throws {
        let change = try builder.deletion(week.summary, subscription: annual())
        let read = try #require(make([record([change], on: "2026-11-10")]).first)
        #expect(!read.hasOfferAfter)
        #expect(!read.isScheduled)
        #expect(read.windows?.firstAfter == AnalyticsDay(PricingSampleData.date("2026-11-11")))
    }

    @Test("A product's prices in one push are one change; newest first; queued last")
    func pricesTogether() throws {
        let price = { (territory: String) in
            PendingChange(
                id: PriceChangeFactory.changeID(productID: SamplePricingCatalog.lumenAnnualID, territoryID: territory), appID: appID,
                section: .subscriptionPricing, group: "Subscription Pricing", title: territory, oldValue: "$39.99", newValue: "$34.99", requests: []
            )
        }
        let offer = try builder.change(for: week, subscription: annual())
        let changes = make(
            [record([price("USA"), price("BRA")], on: "2026-11-02"), record([offer], on: "2026-10-01")],
            queued: [price("DEU")]
        )
        #expect(changes.count == 3)
        #expect(changes[0].kind == .price)
        #expect(changes[0].territoryCodes == ["US", "BR"])
        #expect(changes[0].pushed.count == 2)
        #expect(changes[1].kind == .introductoryOffer)
        #expect(changes[2].isQueued)
        #expect(changes[2].pushed.isEmpty)
    }

    @Test("Other apps, store-page changes and pushes older than 180 days are left out")
    func leftOut() throws {
        let offer = try builder.change(for: week, subscription: annual())
        var other = offer
        other.appID = DebugFixtures.AppID.tempo
        let listing = PendingChange(
            id: "storePage.\(appID).version.v1.en-US.description", appID: appID, section: .storePage, group: "Store Page",
            title: "Description", oldValue: "a", newValue: "b", requests: []
        )
        let old = record([offer], on: "2026-04-01")
        let otherApp = PushRecord(date: today, appID: DebugFixtures.AppID.tempo, appName: "Tempo", title: "Push", pushed: [other])
        #expect(make([old, otherApp, record([listing], on: "2026-11-01")]).isEmpty)
    }

    @Test("Two pushes of the same change are two rows")
    func twoPushes() throws {
        let offer = try builder.change(for: week, subscription: annual())
        let changes = make([record([offer], on: "2026-10-01"), record([offer], on: "2026-11-01")])
        #expect(changes.count == 2)
        #expect(Set(changes.map(\.id)).count == 2)
    }
}
#endif
