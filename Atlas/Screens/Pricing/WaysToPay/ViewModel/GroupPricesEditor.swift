//
//  GroupPricesEditor.swift
//  Atlas
//

import Foundation
import Observation

/// "Lower price for groups" while the person sets it up or changes it: the
/// steps in one country. The others follow when it's added.
@MainActor
@Observable
final class GroupPricesEditor {
    let product: PricingProduct
    let ways: WaysToPay
    @ObservationIgnored private let reader: any WaysToPayReading
    @ObservationIgnored private let today: () -> Date
    /// Apple's points by country, from Pricing's own copy.
    @ObservationIgnored private let readLadders: @MainActor ([String]) async throws -> [String: PricePointLadder]

    private(set) var territoryID: String
    var steps: [GroupPriceDraftStep]
    /// The day new prices start; nil is right away.
    var startDay: String?
    private(set) var isLoading = false
    /// Working out the other countries, after Add to Review & Push.
    private(set) var isFilling = false
    private(set) var failure: AppleErrorCopy?
    private var ladders: [String: PricePointLadder] = [:]

    init(
        product: PricingProduct, ways: WaysToPay, reader: any WaysToPayReading, queued: GroupPricesDraft? = nil, territoryID: String? = nil,
        today: @escaping () -> Date = { .now },
        ladders: @escaping @MainActor ([String]) async throws -> [String: PricePointLadder]
    ) {
        self.product = product
        self.ways = ways
        self.reader = reader
        self.today = today
        readLadders = ladders
        let base = queued?.territoryID ?? territoryID ?? Self.firstTerritory(in: ways)
        self.territoryID = base
        startDay = queued?.startDay
        steps = (queued?.steps ?? ways.prices[base]?.steps ?? []).map(GroupPriceDraftStep.init)
    }

    /// The United States, where prices are set, else a country it's sold in.
    static func firstTerritory(in ways: WaysToPay) -> String {
        let withSteps = ways.groupTerritoryIDs
        return firstTerritory(among: withSteps.isEmpty ? Set(ways.prices.keys) : withSteps)
    }

    static func firstTerritory(among allowed: Set<String>) -> String {
        (["USA"] + WaysToPayText.shownFirst).first(where: allowed.contains) ?? allowed.min() ?? "USA"
    }

    var isNew: Bool { !ways.hasGroupPrices }
    var currency: CurrencyFormat { WaysToPayText.currency(territoryID) }
    /// What the first seat pays: the subscription's price.
    var first: Decimal { ways.prices[territoryID]?.price ?? 0 }

    // MARK: - Reading

    /// Reads the country's points; a first set starts with steps to change.
    func load() async {
        guard ladders[territoryID] == nil else { return }
        isLoading = true
        failure = nil
        defer { isLoading = false }
        do {
            try await ladders.merge(readLadders([territoryID])) { $1 }
            if isNew, steps.isEmpty { steps = Self.startingSteps.compactMap { step(from: $0.seats, share: $0.share) } }
        } catch {
            fail(error)
        }
    }

    /// What Set Up… starts with, as shares of the first seat's price.
    private static let startingSteps: [(seats: Int, share: Decimal)] = [(2, Decimal(90) / 100), (10, Decimal(80) / 100), (50, Decimal(70) / 100)]

    private func step(from seats: Int, share: Decimal) -> GroupPriceDraftStep? {
        ladders[territoryID]?.nearest(to: first * share, rounding: .auto).map { GroupPriceDraftStep(fromSeats: seats, price: $0.customerPrice) }
    }

    private func fail(_ error: any Error) {
        failure = AppleErrorCopy(String(localized: "Apple’s prices didn’t load.", comment: "kind:error"), error: error)
    }

    // MARK: - Editing

    var canAddStep: Bool { steps.count < GroupPriceRule.mostSteps - 1 }

    /// The next step: more seats than the last, a tenth of the first seat's
    /// price cheaper.
    func addStep() {
        guard canAddStep else { return }
        let last = steps.last?.fromSeats ?? 1
        let seats = [2, 5, 10, 25, 50, 100].first { $0 > last }
        let price = (steps.last?.price ?? first) - first / 10
        let point = ladders[territoryID]?.nearest(to: price, rounding: .auto)?.customerPrice
        steps.append(GroupPriceDraftStep(fromSeats: seats, price: point.flatMap { $0 > 0 ? $0 : nil }))
    }

    func remove(_ id: GroupPriceDraftStep.ID) {
        steps.removeAll { $0.id == id }
        keepDayPossible()
    }

    func setSeats(_ seats: Int?, of id: GroupPriceDraftStep.ID) {
        guard let index = steps.firstIndex(where: { $0.id == id }) else { return }
        steps[index].fromSeats = seats
    }

    func setPrice(_ price: Decimal?, of id: GroupPriceDraftStep.ID) {
        guard let index = steps.firstIndex(where: { $0.id == id }) else { return }
        steps[index].price = price
    }

    /// "2 to 9", as the steps stand; "—" while the seats aren't said.
    func range(of step: GroupPriceDraftStep) -> String {
        guard let from = step.fromSeats, let index = steps.firstIndex(where: { $0.id == step.id }) else { return "—" }
        let next = steps.dropFirst(index + 1).compactMap(\.fromSeats).first { $0 > from }
        return WaysToPayText.range(from: from, next: next)
    }

    /// The first day Apple takes: taking every step away needs one more.
    var fewestDays: Int { isRemoval ? GroupPriceRule.daysToRemove : 1 }

    /// Without steps, "right away" and tomorrow are too soon for Apple.
    private func keepDayPossible() {
        guard isRemoval else { return }
        let calendar = Calendar.current
        guard let first = calendar.date(byAdding: .day, value: GroupPriceRule.daysToRemove, to: calendar.startOfDay(for: today())) else { return }
        let day = PriceSchedule.day(of: first)
        startDay = max(startDay ?? day, day)
    }

    /// Return, or the field left: the price goes to Apple's closest one.
    func settlePrice(of id: GroupPriceDraftStep.ID) {
        guard let index = steps.firstIndex(where: { $0.id == id }), let price = steps[index].price,
              let point = ladders[territoryID]?.nearest(to: price)
        else { return }
        steps[index].price = point.customerPrice
    }

    /// Change Country…: the steps as they'd be there.
    func changeTerritory(_ id: String) async {
        guard id != territoryID, let price = ways.prices[id] else { return }
        let old = finished()
        let live = ways.prices[id]?.steps ?? []
        let hadLiveSteps = old == (ways.prices[territoryID]?.steps ?? [])
        isLoading = true
        failure = nil
        defer { isLoading = false }
        do {
            try await ladders.merge(readLadders([id])) { $1 }
        } catch {
            fail(error)
            return
        }
        let filler = GroupPriceFiller(
            territoryID: territoryID, steps: old ?? [], prices: [territoryID: ways.prices[territoryID] ?? price, id: price],
            equalized: [:], ladders: ladders
        )
        let steps = hadLiveSteps && !live.isEmpty ? live : filler.countries()[id] ?? []
        territoryID = id
        self.steps = steps.map(GroupPriceDraftStep.init)
    }

    // MARK: - Result

    /// What Apple would refuse, or a price Apple doesn't have.
    var problem: GroupPriceProblem? {
        GroupPriceRule.problem(in: steps, first: first, currency: currency, sellsToOrganizations: ways.sellsToOrganizations)
    }

    /// The sentence under the table; nil when nothing's wrong.
    var problemText: String? {
        if let problem { return problem.text }
        guard isNew, steps.isEmpty, !isLoading else { return pointProblem }
        return String(localized: "Add a step to give groups a lower price.", comment: "kind:error")
    }

    private var pointProblem: String? {
        guard let ladder = ladders[territoryID] else { return nil }
        for price in steps.compactMap(\.price) where ladder.point(at: price) == nil {
            guard let nearest = ladder.nearest(to: price)?.customerPrice else { continue }
            return String(
                localized: "Apple has no price of \(currency.format(price)). The closest is \(currency.format(nearest)).", comment: "kind:error"
            )
        }
        return nil
    }

    /// The steps with Apple's points; nil while one is missing or wrong.
    private func finished() -> [GroupPriceStep]? {
        guard problem == nil else { return nil }
        let live = ways.prices[territoryID]?.steps ?? []
        let points = steps.compactMap { step -> GroupPriceStep? in
            guard let seats = step.fromSeats, let price = step.price else { return nil }
            let known = live.first { $0.price == price }?.pricePointID ?? ladders[territoryID]?.point(at: price)?.appStoreConnectID
            return known.map { GroupPriceStep(fromSeats: seats, price: price, pricePointID: $0) }
        }
        return points.count == steps.count ? points : nil
    }

    /// The steps of the country on screen, for the example line.
    var exampleSteps: [GroupPriceStep]? { finished().flatMap { $0.isEmpty ? nil : $0 } }

    var isRemoval: Bool { steps.isEmpty && !isNew }

    var canAdd: Bool { problemText == nil && !isLoading && !isFilling && finished() != nil && hasChanges }

    /// Whether the steps differ from what App Store Connect has.
    var hasChanges: Bool { finished() != (ways.prices[territoryID]?.steps ?? []) }

    /// Every country's steps, from Apple's answer; nil when it didn't come.
    func draft() async -> GroupPricesDraft? {
        guard let steps = finished(), let first = ways.prices[territoryID] else { return nil }
        guard !steps.isEmpty else {
            return GroupPricesDraft(territoryID: territoryID, countries: ways.groupTerritoryIDs.reduce(into: [:]) { $0[$1] = [] }, startDay: startDay)
        }
        isFilling = true
        failure = nil
        defer { isFilling = false }
        do {
            let missing = ways.prices.keys.filter { ladders[$0] == nil }.sorted()
            try await ladders.merge(readLadders(missing)) { $1 }
            let equalized = try await reader.groupPrices(for: product, firstPointID: first.pricePointID, steps: steps)
            let filler = GroupPriceFiller(territoryID: territoryID, steps: steps, prices: ways.prices, equalized: equalized, ladders: ladders)
            return GroupPricesDraft(territoryID: territoryID, countries: filler.countries(), startDay: startDay)
        } catch {
            failure = AppleErrorCopy(String(localized: "The other countries’ prices didn’t load.", comment: "kind:error"), error: error)
            return nil
        }
    }
}
