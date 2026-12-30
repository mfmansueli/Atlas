//
//  PriceChangePreviewTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Apple's preview of the prices waiting in Review & Push: what's asked,
/// how the answer reads, and that nothing shows without one.
@MainActor
@Suite("Price change preview")
struct PriceChangePreviewTests {
    /// 9 in the evening of the 29th in GMT: tomorrow is the 30th.
    private let today = Date(timeIntervalSince1970: 1_798_578_000)

    private func change(_ territoryID: String, subscription: String = "monthly", startDay: String? = nil) -> PendingChange {
        let schedule = PriceSchedule(startDay: startDay)
        return PendingChange(
            id: "price.\(subscription).\(territoryID)", appID: "app", section: .subscriptionPricing, group: "Pricing", title: territoryID,
            oldValue: "1", newValue: "2",
            requests: [schedule.request(subscriptionID: subscription, territoryID: territoryID, pricePointID: "new-\(territoryID)").request]
        )
    }

    private func proposals(_ changes: [PendingChange]) -> [PriceChangeProposal] {
        PriceChangeProposal.proposals(in: changes, today: today)
    }

    private func answer(_ types: [String: String]) -> Data {
        let results = types.map { #"{"territoryId":"\#($0.key)","changeType":"\#($0.value)"}"# }.joined(separator: ",")
        return Data(#"{"data":{"attributes":{"changeResults":[\#(results)]}}}"#.utf8)
    }

    // MARK: - What's asked

    @Test func anUndatedPriceIsAskedForTomorrow() {
        #expect(proposals([change("BRA")]) == [
            PriceChangeProposal(subscriptionID: "monthly", territoryID: "BRA", pricePointID: "new-BRA", startDay: "2026-12-30"),
        ])
        #expect(proposals([change("BRA", startDay: "2027-02-01")]).map(\.startDay) == ["2027-02-01"])
        // A day that passed while the change waited.
        #expect(proposals([change("BRA", startDay: "2026-12-01")]).map(\.startDay) == ["2026-12-30"])
    }

    /// Apple answers for a price with its steps, so they're asked together.
    @Test func groupPricesAreAskedWithTheirPrice() throws {
        let steps = [GroupPriceStep(fromSeats: 2, price: 550, pricePointID: "step-JPN")]
        let price = PriceSchedule.immediate.request(subscriptionID: "monthly", territoryID: "JPN", pricePointID: "new-JPN", steps: steps, goesUp: true)
        let change = PendingChange(
            id: "price.monthly.JPN", appID: "app", section: .subscriptionPricing, group: "Pricing", title: "Japan", oldValue: "1", newValue: "2",
            requests: [price.request]
        )
        let proposals = proposals([change])
        #expect(proposals.first?.steps == steps)
        let body = try #require(PriceChangePreviewRequest(subscriptionID: "monthly", proposals: proposals).request.body)
        let text = try #require(String(bytes: body, encoding: .utf8))
        #expect(text.contains(#""additionalPriceTiers":[{"minQuantity":2,"subscriptionPricePointId":"step-JPN"}]"#), "\(text)")
    }

    @Test func onlyPricesThatCanBePushedAreAsked() {
        var blocked = change("BRA")
        blocked.blockedReason = "Not loaded"
        var cancelled = change("JPN")
        cancelled.requests = [ScheduledPriceRemoval(price: SubscriptionPricesFixtures.scheduled().resource).request]
        var offer = change("CHL")
        offer.id = "introOffer.monthly"
        #expect(proposals([blocked, cancelled, offer]).isEmpty)
    }

    @Test func everyCountryGoesInOneRequest() async throws {
        let transport = FakePushTransport(responses: [PriceChangePreviewRequest.path: answer(["BRA": "DECREASE_NOT_PRESERVABLE"])])
        await PriceChangePreviewStore().load(proposals([change("BRA"), change("USA")]), via: transport)

        #expect(transport.sent.count == 1)
        let request = try #require(transport.sent.first)
        #expect(request.method == .post)
        #expect(request.path == "/v1/subscriptionPriceChangePreviews")
        let data = try #require(PushPagedRead.body(of: request)?["data"] as? [String: Any])
        let attributes = try #require(data["attributes"] as? [String: Any])
        let changes = try #require(attributes["proposedChanges"] as? [[String: String]])
        #expect(changes == [
            ["territoryId": "BRA", "startDate": "2026-12-30", "basePricePointId": "new-BRA"],
            ["territoryId": "USA", "startDate": "2026-12-30", "basePricePointId": "new-USA"],
        ])
    }

    @Test func eachSubscriptionIsAskedOnce() async {
        let transport = FakePushTransport(responses: [PriceChangePreviewRequest.path: answer(["BRA": "DECREASE_NOT_PRESERVABLE"])])
        let store = PriceChangePreviewStore()
        let first = proposals([change("BRA"), change("BRA", subscription: "yearly")])
        await store.load(first, via: transport)
        await store.load(first, via: transport)
        #expect(transport.sent.count == 2)

        // One more country asks for that one alone.
        await store.load(first + proposals([change("USA")]), via: transport)
        #expect(transport.sent.count == 3)
    }

    // MARK: - The line

    @Test func theLineComesWithApplesAnswer() async {
        let transport = FakePushTransport(responses: [
            PriceChangePreviewRequest.path: answer(["BRA": "DECREASE_NOT_PRESERVABLE", "USA": "INCREASE_PRESERVABLE"]),
        ])
        let store = PriceChangePreviewStore()
        let asked = proposals([change("BRA"), change("USA")])
        #expect(store.line(for: asked, keepsCurrentPrice: true) == nil)
        await store.load(asked, via: transport)
        #expect(store.line(for: asked, keepsCurrentPrice: true)
            == "Existing subscribers keep their price in the United States and pay less in Brazil.")
        #expect(store.line(for: asked, keepsCurrentPrice: false)
            == "Existing subscribers pay more in the United States and pay less in Brazil.")
    }

    /// The push doesn't depend on it: no line, and no second try.
    @Test func aRefusalLeavesTheLineOut() async {
        let transport = FakePushTransport(failures: [
            PriceChangePreviewRequest.path: AppStoreConnectError.rejected(statusCode: 409, code: "ENTITY_ERROR", detail: "No."),
        ])
        let store = PriceChangePreviewStore()
        let asked = proposals([change("BRA")])
        await store.load(asked, via: transport)
        await store.load(asked, via: transport)
        #expect(transport.sent.count == 1)
        #expect(store.line(for: asked, keepsCurrentPrice: true) == nil)
    }

    @Test func withoutAnAnswerItCanReadThereIsNoLine() async {
        let store = PriceChangePreviewStore()
        let asked = proposals([change("BRA")])
        await store.load(asked, via: FakePushTransport(responses: [PriceChangePreviewRequest.path: answer(["BRA": "SOMETHING_NEW"])]))
        #expect(store.line(for: asked, keepsCurrentPrice: true) == nil)
        await store.load(asked, via: nil)
        #expect(store.line(for: [], keepsCurrentPrice: true) == nil)
    }

    @Test func manyCountriesAreCounted() {
        var types: [String: PriceChangePreviewType] = ["USA": .increase, "GBR": .noChange, "BRA": .decrease, "IND": .decrease]
        #expect(PriceChangePreviewText.line(for: types, keepsCurrentPrice: true)
            == "Existing subscribers keep their price in the United States, pay less in Brazil and India, and pay the same in United Kingdom.")
        for id in ["CAN", "MEX", "CHL"] { types[id] = .increase }
        for id in ["ZAF", "IDN"] { types[id] = .decrease }
        #expect(PriceChangePreviewText.line(for: types, keepsCurrentPrice: true)
            == "Existing subscribers keep their price in 4 countries or regions, pay less in 4, and pay the same in United Kingdom.")
        #expect(PriceChangePreviewText.line(for: [:], keepsCurrentPrice: true) == nil)
    }
}
