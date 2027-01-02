//
//  PushControllerScheduledPriceTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// A price scheduled for later: taken away, replaced, put back and undone.
@MainActor
@Suite("PushController scheduled price")
struct PushControllerScheduledPriceTests {
    private let queue = ChangeQueue()
    private let history = PushHistory()
    /// 9 in the evening of the 29th in GMT: tomorrow is the 30th.
    private let today = Date(timeIntervalSince1970: 1_798_578_000)
    private let scheduled = ScheduledSubscriptionPrice(
        id: "s1", subscriptionID: "monthly", territoryID: "JPN", pricePointID: "later-JPN", startDay: "2027-01-05"
    )

    private func change(_ requests: [PushRequest], restore: [PushRequest] = [], check: ConflictCheck? = nil) -> PendingChange {
        PendingChange(
            id: "price.monthly.JPN", appID: "alba", section: .subscriptionPricing, group: "Subscription Pricing · monthly",
            groupID: "monthly", title: "Japan", oldValue: "¥600", newValue: "¥700", requests: requests, restoreRequests: restore,
            conflictCheck: check
        )
    }

    /// ¥700 as soon as Apple allows, in the scheduled price's place.
    private var replacing: PendingChange {
        change(
            [PriceSchedule.immediate.request(subscriptionID: "monthly", territoryID: "JPN", pricePointID: "new-JPN", replacing: scheduled).request],
            restore: [PriceSchedule.immediate.request(subscriptionID: "monthly", territoryID: "JPN", pricePointID: "old-JPN").request]
        )
    }

    private func transport(
        scheduled: [String: String] = ["monthly.JPN": "s1"], refusedPoints: Set<String> = [],
        refusedDeletes: [String: AppStoreConnectError] = [:], prices: String = "{}"
    ) -> PriceStartTransport {
        PriceStartTransport(
            approved: ["monthly"], earliest: "2026-12-30", scheduled: scheduled,
            refusedPoints: refusedPoints, refusedDeletes: refusedDeletes, prices: Data(prices.utf8)
        )
    }

    private func controller(_ transport: PriceStartTransport, at now: Date? = nil) -> PushController {
        let now = now ?? today
        return PushController(queue: queue, history: history, transport: transport, now: { now })
    }

    private func push(_ change: PendingChange, _ push: PushController) async {
        queue.upsert(change)
        push.push(queue.changes)
        await push.waitUntilFinished()
    }

    @Test func aNewPriceTakesTheScheduledOnesPlace() async {
        let transport = transport()
        let push = controller(transport)
        await self.push(replacing, push)

        #expect(push.title == "1 pushed")
        #expect(transport.log == ["DELETE s1", "POST new-JPN undated", "POST new-JPN 2026-12-30"])
        #expect(transport.taken.map(\.pricePointID) == ["new-JPN"])
        // Apple never sees what only the push reads.
        #expect(transport.sent.allSatisfy { $0.atlas == nil })
    }

    @Test func itsUndoBringsTheScheduledPriceBack() async throws {
        let transport = transport()
        await push(replacing, controller(transport))
        let pushed = try #require(history.lastRecord(for: "alba")?.pushed.first)
        let restore = try #require(pushed.restoreRequests.first.flatMap(SubscriptionPriceCreateRequest.init))

        #expect(restore.pricePointID == "later-JPN")
        #expect(restore.startDay == "2027-01-05")
        #expect(restore.atlas?.replaces?.id == "made-new-JPN")

        await push(change(pushed.restoreRequests), controller(transport))
        #expect(transport.log.suffix(2) == ["DELETE made-new-JPN", "POST later-JPN 2027-01-05"])
    }

    @Test func aRefusedNewPricePutsTheScheduledOneBack() async {
        let transport = transport(refusedPoints: ["new-JPN"])
        let push = controller(transport)
        await self.push(replacing, push)

        #expect(push.title == "0 pushed · 1 failed")
        #expect(queue.changes.count == 1)
        #expect(transport.log.first == "DELETE s1")
        #expect(transport.log.last == "POST later-JPN 2027-01-05")
        #expect(transport.taken.map(\.pricePointID) == ["later-JPN"])
    }

    /// The one put back has another ID: a second try takes that one away.
    @Test func aRetryTakesThePutBackPriceAway() async {
        let transport = transport(refusedPoints: ["new-JPN"])
        let push = controller(transport)
        await self.push(replacing, push)
        await self.push(replacing, push)

        #expect(transport.log.filter { $0.hasPrefix("DELETE") } == ["DELETE s1", "DELETE made-later-JPN"])
        #expect(transport.log.last == "POST later-JPN 2027-01-05")
    }

    @Test func aPriceApplesWontTakeBackIsSaid() async throws {
        let transport = transport(refusedPoints: ["new-JPN", "later-JPN"])
        let push = controller(transport)
        await self.push(replacing, push)

        guard case let .failed(text) = try #require(push.items.first).status else {
            Issue.record("The push didn't fail.")
            return
        }
        let day = PricingText.date(PricingSampleData.date("2027-01-05"))
        #expect(text.hasPrefix("Japan lost its price for \(day): Apple refused the new one. Try again, or set it in Pricing."))
    }

    @Test func cancelOnlyDeletes() async throws {
        let transport = transport()
        let push = controller(transport)
        let cancel = change(
            [ScheduledPriceRemoval(price: scheduled).request], restore: [scheduled.create(startsSoonestOncePassed: true).request]
        )
        #expect(cancel.cancelsScheduledPrice)
        #expect(!cancel.isPriceChange)
        await self.push(cancel, push)

        #expect(push.title == "1 pushed")
        #expect(transport.log == ["DELETE s1"])

        let pushed = try #require(history.lastRecord(for: "alba")?.pushed.first)
        await self.push(change(pushed.restoreRequests), controller(transport))
        #expect(transport.log.last == "POST later-JPN 2027-01-05")
    }

    @Test func aPriceThatHasStartedIsNeverDeleted() async {
        let transport = transport()
        let push = controller(transport, at: Date(timeIntervalSince1970: 1_799_150_400)) // January 5
        await self.push(change([ScheduledPriceRemoval(price: scheduled).request]), push)

        #expect(transport.log.isEmpty)
        let day = PricingText.date(PricingSampleData.date("2027-01-05"))
        #expect(push.items.first?.status == .failed("The price for \(day) has started in Japan, so it stays. Set another one in Pricing."))
    }

    @Test func aPriceGoneAlreadyCountsAsTakenAway() async {
        let transport = PriceStartTransport(approved: ["monthly"], earliest: "2026-12-30")
        let push = controller(transport)
        await self.push(change([ScheduledPriceRemoval(price: scheduled).request]), push)

        #expect(push.title == "1 pushed")
    }

    /// An undo right after a push takes the new price away; one after it
    /// started sends the old price.
    @Test func theUndoOfAPushDependsOnTheDay() async throws {
        let transport = PriceStartTransport(approved: ["monthly"], earliest: "2026-12-30")
        let price = change(
            [PriceSchedule.immediate.request(subscriptionID: "monthly", territoryID: "JPN", pricePointID: "new-JPN").request],
            restore: [PriceSchedule.immediate.request(subscriptionID: "monthly", territoryID: "JPN", pricePointID: "old-JPN").request]
        )
        await push(price, controller(transport))
        let pushed = try #require(history.lastRecord(for: "alba")?.pushed.first)
        let removal = try #require(pushed.restoreRequests.first.flatMap(ScheduledPriceRemoval.init))
        #expect(removal.price.id == "made-new-JPN")
        #expect(removal.whenStarted?.pricePointID == "old-JPN")

        let later = PriceStartTransport(approved: ["monthly"], earliest: "2027-01-02")
        await push(change(pushed.restoreRequests), controller(later, at: Date(timeIntervalSince1970: 1_798_804_800))) // January 1, noon in GMT
        #expect(later.log.last == "POST old-JPN 2027-01-02")

        await push(change(pushed.restoreRequests), controller(transport))
        #expect(transport.log.last == "DELETE made-new-JPN")
    }

    // MARK: - The read before it goes

    private static func price(_ id: String, point: String, start: String?, preserved: Bool = false, tiers: Bool = false) -> String {
        let day = start.map { "\"\($0)\"" } ?? "null"
        let extra = tiers ? #","additionalPriceTiers":{"data":[{"type":"subscriptionPriceTiers","id":"t1"}]}"# : ""
        return """
        {"type":"subscriptionPrices","id":"\(id)","attributes":{"startDate":\(day),"preserved":\(preserved),"planType":"UPFRONT"},
         "relationships":{"territory":{"data":{"type":"territories","id":"JPN"}},
         "subscriptionPricePoint":{"data":{"type":"subscriptionPricePoints","id":"\(point)"}}\(extra)}}
        """
    }

    private static func answer(_ prices: [String]) -> String {
        let points = [("old", "600"), ("kept", "500"), ("later", "800")].map {
            #"{"type":"subscriptionPricePoints","id":"\#($0.0)","attributes":{"customerPrice":"\#($0.1)"}}"#
        }
        let tier = #"{"type":"\#(SubscriptionPriceCreateRequest.stepType)","id":"t1","attributes":{"minQuantity":2}}"#
        return #"{"data":[\#(prices.joined(separator: ","))],"included":[\#((points + [tier]).joined(separator: ","))]}"#
    }

    private func checked(_ change: PendingChange, expected: String) -> PendingChange {
        var change = change
        change.conflictCheck = ConflictCheck(
            path: SubscriptionPriceCheck(subscriptionID: "monthly", territoryID: "JPN").path,
            keyPath: ["included", "0", "attributes", "customerPrice"], expected: expected, format: .currency(code: "JPY", localeIdentifier: "ja_JP")
        )
        return change
    }

    @Test func theCheckReadsTodaysPriceNotAKeptOne() async {
        let prices = Self.answer([
            Self.price("k", point: "kept", start: "2026-06-01", preserved: true),
            Self.price("s1", point: "later", start: "2027-01-05"),
            Self.price("c", point: "old", start: "2026-06-01"),
        ])
        let transport = transport(prices: prices)
        let push = controller(transport)
        await self.push(checked(replacing, expected: "600"), push)

        #expect(push.title == "1 pushed")
    }

    /// A price without the steps the country has would take them away.
    @Test func groupPricesStopAPriceWithoutThem() async {
        let transport = transport(prices: Self.answer([Self.price("c", point: "old", start: nil, tiers: true)]))
        let push = controller(transport)
        await self.push(checked(replacing, expected: "600"), push)

        #expect(transport.log.isEmpty)
        #expect(push.items.first?.status == .failed("Japan has group prices, and this price would remove them. Change both in Ways to Pay."))
    }

    /// One that brings steps along keeps them.
    @Test func aPriceWithItsGroupPricesGoes() async {
        let transport = transport(scheduled: [:], prices: Self.answer([Self.price("c", point: "old", start: nil, tiers: true)]))
        let push = controller(transport)
        let price = SubscriptionPriceCreateRequest(
            subscriptionID: "monthly", territoryID: "JPN", pricePointID: "new-JPN",
            steps: [GroupPriceStep(fromSeats: 2, price: 550, pricePointID: "step-JPN")]
        )
        await self.push(checked(change([price.request]), expected: "600"), push)

        #expect(push.title == "1 pushed")
        #expect(transport.taken.first?.included?.map(\.attributes.minQuantity) == [2])
    }

    /// The read before a second try finds the price the first one put back.
    @Test func aPutBackPriceDoesntStopTheNextTry() {
        let check = SubscriptionPriceCheck(subscriptionID: "monthly", territoryID: "JPN")
        let data = Data(Self.answer([
            Self.price("c", point: "old", start: nil), Self.price("made-later-JPN", point: "later", start: "2027-01-05"),
        ]).utf8)
        #expect(check.stop(replacing, in: data, today: today) == .scheduledMeanwhile(territoryID: "JPN", day: "2027-01-05"))
        #expect(check.stop(replacing, putBack: "made-later-JPN", in: data, today: today) == nil)
        #expect(check.currentPrice(in: data, today: today) == "600")
    }

    @Test func aPriceScheduledMeanwhileStopsTheChange() async {
        let transport = transport(prices: Self.answer([
            Self.price("c", point: "old", start: nil), Self.price("s2", point: "later", start: "2027-02-01"),
        ]))
        let push = controller(transport)
        await self.push(checked(replacing, expected: "600"), push)

        #expect(transport.log.isEmpty)
        let day = PricingText.date(PricingSampleData.date("2027-02-01"))
        #expect(push.items.first?.status == .failed("Japan already has a price for \(day). Refresh Pricing, then set the price again."))
    }
}
