//
//  PendingChangePriceAndWaitingTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Which Pricing changes set a price (so Results applies after a push),
/// which cuts are large enough to confirm, and how long a change says it
/// has waited in Review & Push.
@Suite("Pending change · price and waiting")
struct PendingChangePriceAndWaitingTests {
    private static func change(_ id: String, delta: Int? = nil) -> PendingChange {
        var change = PushFixtures.price("BRA", delta: delta ?? -50)
        change.id = id
        change.deltaPercent = delta
        return change
    }

    @Test func onlyPricesAreReadAsPriceChanges() {
        #expect(Self.change(PriceChangeFactory.changeID(productID: "annual", territoryID: "BRA")).isPriceChange)
        #expect(Self.change(InAppPurchaseCountryPrices.changeID(productID: "lumen.photos")).isPriceChange)
        #expect(!Self.change("introOffer.lumen.annual").isPriceChange)
        #expect(!Self.change(PriceTestChanges.prefix + "start.t1").isPriceChange)
        var cancelled = Self.change("price.annual.BRA")
        cancelled.requests = [ScheduledPriceRemoval(price: SubscriptionPricesFixtures.scheduled().resource).request]
        #expect(!cancelled.isPriceChange, "Only takes a scheduled price away")
        var listing = PushFixtures.listing("Subtitle")
        listing.id = "price.annual.BRA"
        #expect(!listing.isPriceChange, "Another section's change")
    }

    @Test func aCutOfThirtyPercentOrMoreIsLarge() {
        #expect(Self.change("price.annual.BRA", delta: -30).isLargePriceCut)
        #expect(!Self.change("price.annual.BRA", delta: -29).isLargePriceCut)
        #expect(!Self.change("price.annual.BRA", delta: 40).isLargePriceCut)
        #expect(!Self.change("introOffer.lumen.annual", delta: -60).isLargePriceCut)
    }

    /// An offer-only push doesn't offer View Results.
    @Test func aPushOfOffersAloneChangedNoPrices() {
        let offers = PushRecord(
            date: .now, appID: "lumen", appName: "Lumen", title: "Pricing", pushed: [Self.change("introOffer.lumen.annual")]
        )
        #expect(!offers.changedPrices)
        let prices = PushRecord(date: .now, appID: "lumen", appName: "Lumen", title: "Pricing", pushed: [Self.change("price.annual.BRA")])
        #expect(prices.changedPrices)
    }

    @Test func aChangeSaysHowLongItWaited() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        var change = PushFixtures.listing("Subtitle")
        let now = Date(timeIntervalSince1970: 1_794_830_400)
        change.createdAt = now.addingTimeInterval(-3600)
        #expect(change.waitingText(now: now, calendar: calendar) == nil, "Fresh")
        change.createdAt = now.addingTimeInterval(-86400)
        #expect(change.waitingText(now: now, calendar: calendar) == "Waiting 1 day")
        change.createdAt = now.addingTimeInterval(-6 * 86400 - 60)
        #expect(change.waitingText(now: now, calendar: calendar) == "Waiting 6 days")
    }
}
