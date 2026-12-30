//
//  WaysToPayReaderTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What App Store Connect answers about how people pay, put together.
@MainActor
@Suite("Ways to Pay · reader")
struct WaysToPayReaderTests {
    private typealias Fixtures = WaysToPayFixtures

    private let today = PricingSampleData.date("2026-12-29")
    private let availability = SubscriptionAvailabilityReader(subscriptionID: "year")

    private func remote(subscription: String = "", prices: [String], steps: [String] = [], plans: String = "") -> [String: Data] {
        let attributes = subscription.isEmpty
            ? #""state":"APPROVED","subscriptionPeriod":"ONE_YEAR","familySharable":false,"multiSeatStatus":"ENABLED""# : subscription
        let points = ["39.99", "35.99", "31.99", "3.99", "34.99"].map {
            #"{"type":"subscriptionPricePoints","id":"p-\#($0)","attributes":{"customerPrice":"\#($0)"}}"#
        }.joined(separator: ",")
        return [
            WaysToPayReader.subscriptionPath("year"): Data(#"{"data":{"type":"subscriptions","id":"year","attributes":{\#(attributes)}}}"#.utf8),
            WaysToPayReader.pricesPath("year"): Data(#"{"data":[\#(prices.joined(separator: ","))],"included":[\#(points)]}"#.utf8),
            SubscriptionPriceTierReader(subscriptionID: "year").path: Data(#"{"data":[\#(steps.joined(separator: ","))],"included":[\#(points)]}"#.utf8),
            availability.plansPath: Data(#"{"data":[\#(plans)]}"#.utf8),
            SubscriptionPlanAvailability(id: "av1", plan: .upfront).territoriesPath: Data(#"{"data":[{"id":"USA"},{"id":"DEU"}]}"#.utf8),
            SubscriptionPlanAvailability(id: "av2", plan: .monthly).territoriesPath: Data(#"{"data":[{"id":"DEU"}]}"#.utf8),
        ]
    }

    private func price(_ id: String, _ territoryID: String, _ amount: String, plan: String = "UPFRONT", start: String? = nil, steps: [String] = []) -> String {
        let day = start.map { "\"\($0)\"" } ?? "null"
        let tiers = steps.map { #"{"type":"subscriptionPriceTiers","id":"\#($0)"}"# }.joined(separator: ",")
        return """
        {"type":"subscriptionPrices","id":"\(id)","attributes":{"startDate":\(day),"preserved":false,"planType":"\(plan)"},
         "relationships":{"territory":{"data":{"type":"territories","id":"\(territoryID)"}},
         "subscriptionPricePoint":{"data":{"type":"subscriptionPricePoints","id":"p-\(amount)"}},
         "additionalPriceTiers":{"data":[\(tiers)]}}}
        """
    }

    private func step(_ id: String, from seats: Int, _ amount: String) -> String {
        """
        {"type":"subscriptionPriceTiers","id":"\(id)","attributes":{"minQuantity":\(seats)},
         "relationships":{"subscriptionPricePoint":{"data":{"type":"subscriptionPricePoints","id":"p-\(amount)"}}}}
        """
    }

    private static let bothPlans = """
    {"id":"av1","attributes":{"planType":"UPFRONT","availableInNewTerritories":true}},
    {"id":"av2","attributes":{"planType":"MONTHLY","availableInNewTerritories":false}}
    """

    private func ways(_ remote: [String: Data], failures: [String: any Error] = [:]) async throws -> WaysToPay {
        try await WaysToPayReader(transport: ReadFailingTransport(remote: remote, failures: failures), today: { today }).ways(for: Fixtures.yearly)
    }

    @Test func everyWayIsRead() async throws {
        let ways = try await ways(remote(
            prices: [
                price("a", "USA", "39.99", steps: ["t10", "t2"]), price("b", "DEU", "39.99"),
                price("c", "USA", "39.99", start: "2027-01-15", steps: ["t3"]), price("m", "DEU", "3.99", plan: "MONTHLY"),
            ],
            steps: [step("t10", from: 10, "31.99"), step("t2", from: 2, "35.99"), step("t3", from: 2, "34.99")],
            plans: Self.bothPlans
        ))
        #expect(ways.isYearly && ways.isOnAppStore && ways.sellsSeats && !ways.isFamilySharable)
        #expect(ways.territoryIDs == ["USA", "DEU"])
        #expect(ways.prices["USA"]?.steps.map(\.fromSeats) == [2, 10])
        #expect(ways.prices["USA"]?.steps.first?.price == Fixtures.money("35.99"))
        #expect(ways.groupTerritoryIDs == ["USA"])
        #expect(ways.scheduledGroups["USA"]?.steps.map(\.price) == [Fixtures.money("34.99")])
        #expect(ways.scheduledGroups["USA"]?.startDay == "2027-01-15")
        let plan = try #require(ways.monthly.value)
        #expect(plan.availabilityID == "av2")
        #expect(plan.territoryIDs == ["DEU"])
        #expect(plan.prices["DEU"]?.price == Fixtures.money("3.99"))
        #expect(ways.groupsFailure == nil)
    }

    /// Never set up: off, not unread.
    @Test func neverSetUpIsOff() async throws {
        let ways = try await ways(remote(
            prices: [price("a", "USA", "39.99"), price("b", "DEU", "39.99")],
            plans: #"{"id":"av1","attributes":{"planType":"UPFRONT","availableInNewTerritories":true}}"#
        ))
        #expect(ways.monthly.value == MonthlyPlan())
        #expect(!ways.hasGroupPrices)
        #expect(ways.monthlyTerritoryIDs == ["DEU"])
    }

    @Test func familySharingTurnsSeatsOff() async throws {
        let ways = try await ways(remote(
            subscription: #""state":"APPROVED","subscriptionPeriod":"ONE_YEAR","familySharable":true,"multiSeatStatus":"DISABLED""#,
            prices: [price("a", "USA", "39.99")]
        ))
        #expect(ways.isFamilySharable)
        #expect(!ways.sellsSeats)
    }

    /// Each part says when it couldn't be read; the other still shows.
    @Test func aPartThatFailsSaysSo() async throws {
        let error = AppStoreConnectError.server(statusCode: 500, code: nil, detail: nil)
        let remote = remote(prices: [price("a", "USA", "39.99", steps: ["t2"])], steps: [step("t2", from: 2, "35.99")], plans: Self.bothPlans)
        let noPlans = try await ways(remote, failures: ["planAvailabilities": error])
        #expect(noPlans.monthly.failure != nil)
        #expect(noPlans.prices["USA"]?.steps.count == 1)
        // Without where it's sold, the countries with a price stand in.
        #expect(noPlans.territoryIDs == ["USA"])
        let noSteps = try await ways(remote, failures: ["subscriptionPriceTiers?": error])
        #expect(noSteps.groupsFailure != nil)
        #expect(noSteps.monthly.value != nil)
    }

    /// Half a set is never shown as a whole one.
    @Test func aStepThatsMissingIsAFailure() async throws {
        let ways = try await ways(remote(prices: [price("a", "USA", "39.99", steps: ["t2", "t10"])], steps: [step("t2", from: 2, "35.99")]))
        #expect(ways.groupsFailure != nil)
        #expect(ways.prices["USA"]?.steps.isEmpty == true)
    }

    @Test func withoutPricesNothingIsSaid() async {
        let error = AppStoreConnectError.server(statusCode: 500, code: nil, detail: nil)
        await #expect(throws: AppStoreConnectError.self) {
            try await ways(remote(prices: []), failures: ["/prices?": error])
        }
    }

    // MARK: - Apple's prices

    @Test func appleWorksTheStepsOutForEveryCountry() async throws {
        let answer = Data(#"""
        {"data":{"attributes":{"equalizedPrices":[
          {"territoryId":"DEU","basePricePointId":"DEU-39.99",
           "additionalPriceTiers":[{"minQuantity":2,"subscriptionPricePointId":"DEU-35.99"}]}]}}}
        """#.utf8)
        let transport = FakePushTransport(responses: [WaysToPayReader.equalizationsPath: answer])
        let prices = try await WaysToPayReader(transport: transport)
            .groupPrices(for: Fixtures.yearly, firstPointID: "USA-39.99", steps: [Fixtures.american[0]])
        #expect(prices["DEU"] == EqualizedGroupPrice(firstPointID: "DEU-39.99", points: [2: "DEU-35.99"]))

        let body = try #require(transport.sent.first.flatMap(PushPagedRead.body(of:)))
        let data = try #require(body["data"] as? [String: Any])
        let tiers = (data["attributes"] as? [String: Any])?["additionalPriceTiers"] as? [[String: Any]]
        #expect(tiers?.first?["minQuantity"] as? Int == 2)
        #expect(tiers?.first?["subscriptionPricePointId"] as? String == "USA-35.99")
    }

    /// Apple's monthly points depend on the yearly price they go with.
    @Test func monthlyPointsNameTheYearlyPrice() async throws {
        let path = WaysToPayReader.monthlyPointsPath("year", yearly: [("DEU", "DEU-39.99")])
        #expect(path.contains("filter%5BplanType%5D=MONTHLY"))
        #expect(path.contains("filter%5BupfrontPricePointId%5D=DEU-39.99"))
        let answer = Data(#"""
        {"data":[{"type":"subscriptionPricePoints","id":"m1","attributes":{"customerPrice":"3.99"},
          "relationships":{"territory":{"data":{"type":"territories","id":"DEU"}}}}]}
        """#.utf8)
        let ladders = try await WaysToPayReader(transport: FakePushTransport(remote: [path: answer]))
            .monthlyPoints(for: Fixtures.yearly, yearly: ["DEU": "DEU-39.99"])
        #expect(ladders["DEU"]?.points.map(\.appStoreConnectID) == ["m1"])
        #expect(ladders["DEU"]?.currencyCode == "EUR")
    }

    @Test func theOtherCountriesPricesComeFromApple() async throws {
        let path = WaysToPayReader.monthlyPricesPath(pointID: "m-DEU-3.99", yearlyPointID: "DEU-39.99")
        #expect(path.contains("/adjustedEqualizations?filter%5BplanType%5D=MONTHLY"))
        let answer = Data(#"""
        {"data":[{"type":"subscriptionPricePoints","id":"m-GBR-3.49","attributes":{"customerPrice":"3.49"},
          "relationships":{"territory":{"data":{"type":"territories","id":"GBR"}}}}]}
        """#.utf8)
        let prices = try await WaysToPayReader(transport: FakePushTransport(remote: [path: answer]))
            .monthlyPrices(from: Fixtures.monthPoint("DEU", "3.99"), yearlyPointID: "DEU-39.99")
        #expect(prices == ["GBR": Fixtures.monthPoint("GBR", "3.49")])
    }
}
