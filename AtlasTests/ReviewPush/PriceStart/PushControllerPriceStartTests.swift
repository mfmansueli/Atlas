//
//  PushControllerPriceStartTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Prices of an approved subscription, which Apple only takes dated.
@MainActor
@Suite("PushController price start")
struct PushControllerPriceStartTests {
    private let queue = ChangeQueue()
    private let history = PushHistory()
    private let countries = ["AGO", "AZE", "BRA", "CHL", "DEU", "FRA", "GBR", "ITA", "JPN", "MEX", "PRT", "USA"]
    /// 9 in the evening of the 29th in GMT: tomorrow is the 30th.
    private let today = Date(timeIntervalSince1970: 1_798_578_000)

    private func controller(_ transport: any PushTransport) -> PushController {
        let today = today
        return PushController(queue: queue, history: history, transport: transport, now: { today })
    }

    private func price(_ territory: String, subscription: String = "monthly", schedule: PriceSchedule = .immediate) throws -> PendingChange {
        func request(_ point: String, _ schedule: PriceSchedule) throws -> PushRequest {
            try PushRequest.json(
                .post, "/v1/subscriptionPrices",
                schedule.request(subscriptionID: subscription, territoryID: territory, pricePointID: "\(point)-\(territory)")
            )
        }
        return try PendingChange(
            id: "price.\(subscription).\(territory)",
            appID: "alba",
            section: .subscriptionPricing,
            group: "Subscription Pricing · \(subscription)",
            groupID: subscription,
            groupNote: schedule.note,
            title: territory,
            oldValue: "old",
            newValue: "new",
            requests: [request("new", schedule)],
            restoreRequests: [request("old", .immediate)]
        )
    }

    private func push(_ changes: [PendingChange], _ transport: PriceStartTransport) async -> PushController {
        let push = controller(transport)
        queue.upsert(contentsOf: changes)
        push.push(queue.changes)
        await push.waitUntilFinished()
        return push
    }

    private func days(_ prices: [SubscriptionPriceCreateRequest]) -> Set<String?> {
        Set(prices.map(\.data.attributes.startDate))
    }

    @Test func anApprovedSubscriptionsPricesStartTomorrow() async throws {
        let transport = PriceStartTransport(approved: ["monthly"], earliest: "2026-12-30")
        let push = try await push(countries.map { try price($0) }, transport)

        #expect(push.title == "12 pushed")
        #expect(queue.changes.isEmpty)
        #expect(transport.taken.count == countries.count)
        #expect(days(transport.taken) == ["2026-12-30"])
        // Only the first few, sent at once, find out.
        #expect(transport.sent.count { $0.data.attributes.startDate == nil } <= 8)
        #expect(push.priceStarts.accepted == "2026-12-30")
    }

    @Test func theDayAppleNamesIsUsed() async throws {
        let transport = PriceStartTransport(approved: ["monthly"], earliest: "2026-12-31")
        let push = try await push(countries.map { try price($0) }, transport)

        #expect(push.title == "12 pushed")
        #expect(days(transport.taken) == ["2026-12-31"])
    }

    @Test func aSubscriptionNotApprovedYetStaysUndated() async throws {
        let transport = PriceStartTransport(approved: ["monthly"], earliest: "2026-12-30")
        let push = try await push([price("BRA"), price("BRA", subscription: "yearly")], transport)

        #expect(push.title == "2 pushed")
        let yearly = transport.taken.filter { $0.data.relationships.subscription.data.id == "yearly" }
        #expect(days(yearly) == [nil])
    }

    @Test func aDayThePersonChoseIsNeverMoved() async throws {
        let transport = PriceStartTransport(approved: ["monthly"], earliest: "2026-12-31")
        let push = try await push([price("BRA", schedule: PriceSchedule(startDay: "2026-12-30"))], transport)

        #expect(push.title == "1 failed")
        #expect(transport.sent.count == 1)
        #expect(queue.changes.count == 1)
    }

    @Test func activityKeepsTheDayItStarts() async throws {
        let transport = PriceStartTransport(approved: ["monthly"], earliest: "2026-12-30")
        _ = try await push([price("BRA", schedule: PriceSchedule(preservesCurrentPrice: false))], transport)

        let pushed = try #require(history.lastRecord(for: "alba")?.pushed.first)
        #expect(PriceSchedule(change: pushed) == PriceSchedule(startDay: "2026-12-30", preservesCurrentPrice: false))
        #expect(pushed.groupNote == "Prices change on Dec 30, 2026")
    }

    @Test func theSheetSaysWhichDay() async throws {
        let transport = PriceStartTransport(approved: ["monthly"], earliest: "2026-12-30")
        let push = try await push([price("BRA")], transport)

        let note = PushProgressNote.notes(for: push, subtitle: "").first { $0.id == "push.note.priceStart" }
        #expect(note?.text == "Prices start on Dec 30, 2026, the first day Apple allows.")
    }

    @Test func anotherRefusalIsLeftAsItIs() async throws {
        let transport = SideBySideTransport(refusedOnce: ["new-BRA"])
        let push = controller(transport)
        try queue.upsert(contentsOf: [price("BRA")])
        push.push(queue.changes)
        await push.waitUntilFinished()

        #expect(transport.sent.count == 1)
        #expect(push.title == "1 failed")
    }

    /// The test price would go in with nothing to bring the old one back.
    @Test func aPriceTestOfAnApprovedSubscriptionChangesNothing() async throws {
        let test = PriceTestFixtures.test(state: .queued, startedOn: nil)
        let transport = PriceStartTransport(approved: [test.productID], earliest: "2026-12-30")
        let push = await push([PriceTestChanges.start(test, appID: "alba", source: .you)], transport)

        #expect(transport.taken.isEmpty)
        let text = try #require(PriceTestNeedsTwoDates().errorDescription)
        #expect(push.items.first?.status == .failed(text))
    }

    @Test func aPriceTestDoesntBorrowAnotherPricesDay() async throws {
        let test = PriceTestFixtures.test(state: .queued, startedOn: nil)
        let transport = PriceStartTransport(approved: [test.productID], earliest: "2026-12-30")
        _ = try await push([price("BRA", subscription: test.productID), PriceTestChanges.start(test, appID: "alba", source: .you)], transport)

        #expect(transport.taken.map(\.data.relationships.territory.data.id) == ["BRA"])
    }
}
#endif
