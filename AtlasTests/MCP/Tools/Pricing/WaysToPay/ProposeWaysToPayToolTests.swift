//
//  ProposeWaysToPayToolTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// `propose_ways_to_pay` over Lumen Plus Annual: $39.99 a year in the
/// United States, 39,99 € in Germany.
@MainActor
@Suite("propose_ways_to_pay")
struct ProposeWaysToPayToolTests {
    private typealias Fixtures = MCPPricingFixtures
    private let changes = ChangeQueue()
    private let store = WaysToPaySuggestionStore()

    private func call(
        _ arguments: [String: JSONValue], state: WaysToPayDebugState = .off, productID: String = Fixtures.annual
    ) async throws -> MCPToolOutcome {
        let store = store
        let tool = ProposeWaysToPayTool(
            now: { Date(timeIntervalSince1970: 1_798_578_000) }, store: { store }, reader: { _ in DebugWaysToPayReader(state: state) }
        )
        let base: [String: JSONValue] = [
            "appId": .string(Fixtures.lumen), "productId": .string(productID),
            "title": "Offer it in 173 countries", "why": "31 of your last 100 subscribers leave before month 4.",
        ]
        return try await Fixtures.call(tool, base.merging(arguments) { $1 }, changes: changes)
    }

    private func monthly(_ arguments: [String: JSONValue] = [:], state: WaysToPayDebugState = .off) async throws -> MCPToolOutcome {
        try await call(["way": "monthly", "territory": "DEU", "monthlyPrice": .double(3.99)].merging(arguments) { $1 }, state: state)
    }

    private func groups(_ steps: [(seats: Int, price: Double)], state: WaysToPayDebugState = .off) async throws -> MCPToolOutcome {
        let list = steps.map { JSONValue.object(["fromSeats": .int($0.seats), "price": .double($0.price)]) }
        return try await call(["way": "groups", "territory": "USA", "steps": .array(list)], state: state)
    }

    private func reason(_ outcome: MCPToolOutcome) throws -> String {
        #expect(outcome.result["status"] == "refused")
        #expect(store.suggestions(for: Fixtures.lumen).isEmpty)
        return try #require(outcome.result["reason"]?.stringValue)
    }

    // MARK: - What the person gets

    /// It waits inside its card: nothing is queued.
    @Test func payingMonthlyIsSuggestedInItsCard() async throws {
        let outcome = try await monthly()
        #expect(outcome.result["status"] == "suggested")
        #expect(outcome.result["shows"] == "Also 3,99 € a month in Germany, and Apple’s automatic prices elsewhere")
        let suggestion = try #require(store.suggestion(for: Fixtures.lumen, productID: Fixtures.annual, way: .monthly))
        #expect(suggestion.territoryID == "DEU")
        #expect(suggestion.monthlyPrice == PricingFixtures.money("3.99"))
        #expect(suggestion.territoryIDs == nil)
        #expect(suggestion.source == Fixtures.client)
        #expect(changes.changes.isEmpty)
    }

    @Test func onlySomeCountries() async throws {
        #expect(try await monthly(["territories": ["GB", "DEU"]]).result["status"] == "suggested")
        #expect(store.suggestion(for: Fixtures.lumen, productID: Fixtures.annual, way: .monthly)?.territoryIDs == ["DEU", "GBR"])
    }

    @Test func stepsForGroups() async throws {
        let outcome = try await groups([(2, 35.99), (10, 31.99)])
        #expect(outcome.result["shows"] == "$35.99 from 2 seats, $31.99 from 10 seats in the United States")
        #expect(store.suggestion(for: Fixtures.lumen, productID: Fixtures.annual, way: .groups)?.steps.map(\.fromSeats) == [2, 10])
    }

    @Test func itsOwnSuggestionIsTakenBack() async throws {
        _ = try await monthly()
        #expect(try await call(["withdraw": true]).result["status"] == "withdrawn")
        #expect(store.suggestions(for: Fixtures.lumen).isEmpty)
        #expect(try await reason(call(["withdraw": true])) == "No suggestion of yours waits for Lumen Plus Annual.")
    }

    // MARK: - What Apple would refuse

    @Test func aMonthOutsideApplesRangeSaysTheRange() async throws {
        let low = try await reason(monthly(["monthlyPrice": .double(2.99)]))
        #expect(low.hasPrefix("12 payments come to 35,88 €, less than the 39,99 € for a year."), "\(low)")
        #expect(low.hasSuffix("Apple’s range is 3,34 €–4,99 €."), "\(low)")
        let high = try await reason(monthly(["monthlyPrice": .double(5.99)]))
        #expect(high.hasSuffix("Apple’s range is 3,34 €–4,99 €."), "\(high)")
    }

    @Test func applesOwnPricesOnly() async throws {
        let month = try await reason(monthly(["monthlyPrice": .double(3.995)]))
        #expect(month.hasSuffix("isn’t one of Apple’s prices there. The closest are 3,99 € and 4,00 €."), "\(month)")
        let step = try await reason(groups([(2, 35.55)]))
        #expect(step.hasPrefix("steps[0]: $35.55 isn’t one of Apple’s prices there."), "\(step)")
    }

    @Test func countriesAppleLeavesOut() async throws {
        #expect(try await reason(monthly(["territory": "USA"])).hasPrefix("territory has to be a country it’s offered in"))
        let named = try await reason(monthly(["territories": ["DEU", "SGP"]]))
        #expect(named == "Apple doesn’t offer monthly payments in Singapore. Leave it out.")
    }

    /// Paying monthly for 12 months is a yearly subscription's: the answer
    /// names it.
    @Test func aMonthlySubscriptionPointsToTheYearlyOne() async throws {
        let outcome = try await call(["way": "monthly", "monthlyPrice": .double(3.99)], productID: SamplePricingCatalog.lumenMonthlyID)
        #expect(
            try reason(outcome)
                == "Only a 1-year subscription can be paid monthly for 12 months. Propose it for Lumen Plus Annual (\(Fixtures.annual))."
        )
    }

    @Test func eachStepCostsLess() async throws {
        let dearer = try await reason(groups([(2, 31.99), (10, 35.99)]))
        #expect(dearer == "steps[1]: Each step has to cost less than the one before. Set it under $31.99.")
        #expect(try await reason(groups([])).hasPrefix("steps is empty."))
    }

    @Test func familySharingSellsNoSeats() async throws {
        let refusal = try await reason(groups([(2, 35.99)], state: .familySharing))
        #expect(refusal.hasPrefix("Family Sharing is on for Lumen Plus Annual"), "\(refusal)")
    }

    /// Apple keeps one new price per country.
    @Test func newPricesOnTheirWayComeFirst() async throws {
        let refusal = try await reason(groups([(2, 34.99)], state: .scheduled))
        #expect(refusal == "New prices start on \(WaysToPayText.day("2027-01-15")), and Apple keeps one new price per country. Propose it after that day.")
    }

    // MARK: - What Atlas doesn't show

    /// Unread is never taken for off.
    @Test func whatCouldntBeReadIsntSuggestedOver() async throws {
        #expect(try await reason(monthly(state: .unread)).contains("couldn’t be read"))
        #expect(try await reason(groups([(2, 35.99)], state: .unread)).contains("couldn’t be read"))
        await #expect(throws: MCPToolError.self) { try await monthly(state: .failed) }
    }

    @Test func nothingPromisesMoney() async throws {
        let why = try await reason(monthly(["why": "It could raise your revenue by 20%."]))
        #expect(why.hasPrefix("why says “revenue”."), "\(why)")
        #expect(try await reason(monthly(["title": "Earn more in 173 countries"])).hasPrefix("title says “earn”."))
    }

    @Test func whatIsOnAlreadyIsNoSuggestion() async throws {
        #expect(try await reason(monthly(state: .live)) == "It’s 3,99 € a month there already. Nothing to change.")
        #expect(
            try await reason(groups([(2, 35.99), (10, 31.99), (50, 27.99)], state: .live)) == "Groups pay these prices already. Nothing to change."
        )
    }

    @Test func aChangeInReviewAndPushComesFirst() async throws {
        let product = try #require(SamplePricingCatalog.catalog(for: Fixtures.lumen).product(id: Fixtures.annual))
        let factory = WaysToPayChangeFactory(appID: Fixtures.lumen, product: product, ways: DebugWaysToPay.ways(for: product, state: .off))
        let point = WaysToPayPoint(price: PricingFixtures.money("3.99"), pricePointID: "m-DEU")
        try changes.upsert(#require(factory.monthly(MonthlyPlanDraft(territoryID: "DEU", prices: ["DEU": point]))))

        #expect(try await reason(monthly()).hasSuffix("waits in Review & Push. Propose again after the person pushes or undoes it."))
        #expect(try await groups([(2, 35.99)]).result["status"] == "suggested")
    }

    @Test func anInAppPurchaseHasNone() async throws {
        let outcome = try await call(["way": "groups"], productID: Fixtures.lifetime)
        #expect(try reason(outcome) == "Ways to Pay is for subscriptions; Lumen Lifetime is an in-app purchase.")
    }

    @Test func theWayHasToBeOneOfTwo() async throws {
        await #expect(throws: MCPToolError.self) { try await call(["way": "weekly"]) }
        await #expect(throws: MCPToolError.self) { try await call([:]) }
    }
}
#endif
