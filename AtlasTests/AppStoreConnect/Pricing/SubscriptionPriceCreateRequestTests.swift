//
//  SubscriptionPriceCreateRequestTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// `POST /v1/subscriptionPrices` with and without steps for groups.
@Suite("Subscription price request")
struct SubscriptionPriceCreateRequestTests {
    private let steps = [
        GroupPriceStep(fromSeats: 2, price: 36, pricePointID: "p36"), GroupPriceStep(fromSeats: 10, price: 32, pricePointID: "p32"),
    ]

    private func price(steps: [GroupPriceStep] = [], plan: SubscriptionPlanType = .upfront) -> SubscriptionPriceCreateRequest {
        SubscriptionPriceCreateRequest(
            subscriptionID: "year", territoryID: "USA", pricePointID: "p40", preserveCurrentPrice: false, startDate: "2027-01-15", plan: plan, steps: steps
        )
    }

    private func body(_ price: SubscriptionPriceCreateRequest) throws -> [String: Any] {
        try #require(PushPagedRead.body(of: price.request))
    }

    /// Each step is made with the price: the price names it by a stand-in
    /// ID, and it comes in `included`.
    @Test func stepsComeWithThePrice() throws {
        let body = try body(price(steps: steps).asSent)
        let data = try #require(body["data"] as? [String: Any])
        let tiers = try #require((data["relationships"] as? [String: Any])?["additionalPriceTiers"] as? [String: Any])
        let named = try #require(tiers["data"] as? [[String: String]])
        #expect(named.map { $0["id"] } == ["${step-2}", "${step-10}"])
        let included = try #require(body["included"] as? [[String: Any]])
        #expect(included.map { $0["id"] as? String } == ["${step-2}", "${step-10}"])
        #expect(included.allSatisfy { $0["type"] as? String == "subscriptionPriceTiers" })
        #expect(included.map { ($0["attributes"] as? [String: Any])?["minQuantity"] as? Int } == [2, 10])
        #expect(included.map { PushPagedRead.relationshipID("subscriptionPricePoint", of: $0) } == ["p36", "p32"])
    }

    /// What only the push reads never reaches Apple.
    @Test func applesCopyHasNoNote() throws {
        let price = price(steps: steps)
        #expect(try body(price)["atlas"] != nil)
        #expect(try body(price.asSent)["atlas"] == nil)
        #expect(price.steps == steps)
    }

    @Test func aPriceWithoutStepsNamesNone() throws {
        let body = try body(price(plan: .monthly))
        #expect(body["included"] == nil)
        #expect(body["atlas"] == nil)
        let data = try #require(body["data"] as? [String: Any])
        #expect((data["relationships"] as? [String: Any])?["additionalPriceTiers"] == nil)
        #expect((data["attributes"] as? [String: Any])?["planType"] as? String == "MONTHLY")
    }

    @Test func aQueuedPriceIsReadBack() {
        let price = price(steps: steps)
        #expect(SubscriptionPriceCreateRequest(price.request) == price)
        #expect(SubscriptionPriceCreateRequest(price.request)?.starting(on: nil).startDay == nil)
    }
}
