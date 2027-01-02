//
//  ScheduledPriceChangeTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What Pricing queues for a country with a price scheduled in App Store
/// Connect, and for one with prices for groups.
@Suite("Scheduled price changes")
struct ScheduledPriceChangeTests {
    private let japan: Territory
    private let current = PricePoint(customerPrice: 600, proceeds: 510, appStoreConnectID: "price-600")
    private let new = PricePoint(customerPrice: 700, proceeds: 595, appStoreConnectID: "price-700")
    private let product: PricingProduct
    private let planned: ScheduledPrice

    init() throws {
        japan = try PricingFixtures.territory("JPN")
        product = try #require(SamplePricingCatalog.catalog(for: DebugFixtures.AppID.lumen).product(id: SamplePricingCatalog.lumenAnnualID))
        planned = SubscriptionPricesFixtures.scheduled(subscriptionID: product.id)
    }

    private func sheet(scheduled: [String: ScheduledPrice], groups: [GroupPriceStep]? = nil, monthly: Decimal? = nil) -> ProductPriceSheet {
        var sheet = ProductPriceSheet(
            productID: product.id, baseTerritoryID: "USA", basePrice: 4,
            prices: ["JPN": TerritoryPrice(territoryID: "JPN", current: current, equalized: current, equalizationMultiplier: 150)]
        )
        sheet.scheduled = scheduled
        if let groups { sheet.groupPrices["JPN"] = CountryGroupPrices(steps: groups) }
        if let monthly { sheet.monthlyPlan["JPN"] = PricePoint(customerPrice: monthly, proceeds: monthly) }
        return sheet
    }

    private func change(to point: PricePoint, in sheet: ProductPriceSheet) -> PendingChange? {
        PriceChangeFactory(appID: "app", product: product, sheet: sheet).countryChange(for: japan, to: point, in: sheet, source: .you)
    }

    @Test func aNewPriceNamesTheOneItReplaces() throws {
        let change = try #require(change(to: new, in: sheet(scheduled: ["JPN": planned])))
        let price = try #require(change.requests.first.flatMap(SubscriptionPriceCreateRequest.init))
        #expect(change.requests.count == 1)
        #expect(price.atlas?.replaces == planned.resource)
        #expect(change.isPriceChange)
        #expect(change.creation?.fields.first?.oldValue == "¥600, ¥800 from \(WaysToPayText.shortDay("2027-01-05"))")
        #expect(change.takesAway("later", territoryID: "JPN"))
        #expect(!change.takesAway("another", territoryID: "JPN"))
    }

    @Test func withoutOneThereIsNothingToReplace() throws {
        let change = try #require(change(to: new, in: sheet(scheduled: [:])))
        #expect(change.requests.first.flatMap(SubscriptionPriceCreateRequest.init)?.atlas == nil)
    }

    /// The scheduled price in question is never sent as today's price.
    @Test func todaysPriceTakesTheScheduledOneAway() throws {
        let change = try #require(change(to: current, in: sheet(scheduled: ["JPN": planned])))
        #expect(change.cancelsScheduledPrice)
        #expect(!change.isPriceChange)
        #expect(change.requests.first.flatMap(ScheduledPriceRemoval.init)?.price == planned.resource)
        #expect(change.requests.map(\.path) == ["/v1/subscriptionPrices/later"])
        let field = try #require(change.creation?.fields.first)
        #expect(field.oldValue == "¥800 from \(WaysToPayText.shortDay("2027-01-05"))")
        #expect(field.newValue == "Stays ¥600")
        // Undo schedules it again, or sets it at once when its day has passed.
        let back = try #require(change.restoreRequests.first.flatMap(SubscriptionPriceCreateRequest.init))
        #expect(back.startDay == "2027-01-05")
        #expect(back.atlas?.startsSoonestOncePassed == true)
    }

    @Test func todaysPriceWithoutAScheduledOneIsNoChange() {
        #expect(change(to: current, in: sheet(scheduled: [:])) == nil)
    }

    private let steps = [
        GroupPriceStep(fromSeats: 2, price: 550, pricePointID: "price-550"), GroupPriceStep(fromSeats: 10, price: 500, pricePointID: "price-500"),
    ]

    /// Apple takes a price and its steps as one: today's go with the new one.
    @Test func groupPricesGoWithTheNewPrice() throws {
        let change = try #require(change(to: new, in: sheet(scheduled: [:], groups: steps)))
        #expect(change.blockedReason == nil)
        #expect(change.requests.first.flatMap(SubscriptionPriceCreateRequest.init)?.steps == steps)
        #expect(change.restoreRequests.first.flatMap(SubscriptionPriceCreateRequest.init)?.steps == steps)
    }

    /// Nobody can keep a price that goes down with steps, whatever the
    /// schedule says; the schedule itself doesn't change.
    @Test func aLowerPriceWithStepsReachesEveryone() throws {
        let lower = PricePoint(customerPrice: 580, proceeds: 500, appStoreConnectID: "price-580")
        let change = try #require(change(to: lower, in: sheet(scheduled: [:], groups: steps)))
        let price = try #require(change.requests.first.flatMap(SubscriptionPriceCreateRequest.init))
        #expect(!price.data.attributes.preserveCurrentPrice)
        #expect(PriceSchedule(change: change)?.preservesCurrentPrice == true)
        let higher = try #require(self.change(to: new, in: sheet(scheduled: [:], groups: steps)))
        #expect(higher.requests.first.flatMap(SubscriptionPriceCreateRequest.init)?.data.attributes.preserveCurrentPrice == true)
    }

    @Test func aPriceUnderTheStepsIsBlocked() throws {
        let under = PricePoint(customerPrice: 550, proceeds: 460, appStoreConnectID: "price-550")
        let change = try #require(change(to: under, in: sheet(scheduled: [:], groups: steps)))
        #expect(change.blockedReason == "Groups in Japan pay ¥550 from 2 seats. Go above it, or change both in Ways to Pay.")
    }

    /// 12 payments have to stay between the yearly price and 1.5 times it.
    @Test func aPriceTheMonthlyPaymentsDontFitIsBlocked() throws {
        let change = try #require(change(to: new, in: sheet(scheduled: [:], monthly: 55)))
        #expect(change.blockedReason == "12 monthly payments in Japan come to ¥660, less than this price. Raise them first in Ways to Pay.")
        #expect(try #require(self.change(to: new, in: sheet(scheduled: [:], monthly: 60))).blockedReason == nil)
    }

    // MARK: - The queue

    @Test func theLineSaysWhichCountryKeepsItsPrice() throws {
        let field = PricesByCountryChanges.cancelField(territory: japan, scheduled: planned, current: 600, source: .you)
        let item = try #require(PricesByCountryChanges.summaryItem(field))
        #expect(PricesByCountrySummary.text([item]) == "Japan keeps today’s price. Applies when you push.")
        // It holds no price to read back.
        #expect(PricesByCountryChanges.reading(field) == nil)
    }

    /// Reschedule applies to prices, not to one that only goes.
    @Test func aScheduleLeavesACancellationAlone() throws {
        let change = try #require(change(to: current, in: sheet(scheduled: ["JPN": planned])))
        #expect(PriceSchedule(change: change) == nil)
        #expect(PriceSchedule(startDay: "2027-02-01").applied(to: change) == change)
    }

    @Test func aScheduleKeepsWhatThePriceReplaces() throws {
        let change = try #require(change(to: new, in: sheet(scheduled: ["JPN": planned])))
        let dated = PriceSchedule(startDay: "2027-02-01").applied(to: change)
        let price = try #require(dated.requests.first.flatMap(SubscriptionPriceCreateRequest.init))
        #expect(price.startDay == "2027-02-01")
        #expect(price.atlas?.replaces == planned.resource)
    }

    /// The queue is on disk: closing Atlas keeps what the push takes away.
    @Test func theQueuedStepsReadBack() throws {
        let changes = try [current, new].map { try #require(change(to: $0, in: sheet(scheduled: ["JPN": planned]))) }
        let read = try JSONDecoder().decode([PendingChange].self, from: JSONEncoder().encode(changes))
        #expect(read == changes)
        #expect(read[0].cancelsScheduledPrice)
    }
}
