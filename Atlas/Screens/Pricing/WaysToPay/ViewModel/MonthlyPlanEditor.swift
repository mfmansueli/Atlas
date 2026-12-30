//
//  MonthlyPlanEditor.swift
//  Atlas
//

import Foundation
import Observation

/// "Pay monthly, stay 12 months" while the person sets it up or changes it:
/// the price in one country, what it makes in the others, and where it's
/// offered. Nothing is queued until Add to Review & Push.
@MainActor
@Observable
final class MonthlyPlanEditor {
    let product: PricingProduct
    let ways: WaysToPay
    /// What's on today; nothing while it's set up for the first time.
    let plan: MonthlyPlan
    /// The country the price is set in.
    let territoryID: String
    @ObservationIgnored private let reader: any WaysToPayReading

    /// The month's price as typed; it may not be one of Apple's.
    private(set) var price: Decimal?
    private(set) var isLoading = false
    /// The other countries' prices are on their way.
    private(set) var isFilling = false
    private(set) var failure: AppleErrorCopy?
    /// Countries it's offered in from now on.
    private(set) var chosen: Set<String>
    private(set) var isEverywhere: Bool
    /// The day new prices start; nil is right away.
    var startDay: String?

    /// Apple's points for a month, by country, as they're read.
    private var ladders: [String: PricePointLadder] = [:]
    /// The other countries' prices that go with `price`.
    private var filled: [String: WaysToPayPoint] = [:]
    /// Today's (or the queued) prices, which stay while `price` does.
    private let kept: [String: WaysToPayPoint]
    private let startingPrice: Decimal?
    /// Prices the person set apart, as typed.
    private(set) var byHand: [String: Decimal]
    @ObservationIgnored private var equalized: [String: [String: WaysToPayPoint]] = [:]
    @ObservationIgnored private var fillTask: Task<Void, Never>?

    /// `queued` opens a change that waits in Review & Push again.
    init(product: PricingProduct, ways: WaysToPay, reader: any WaysToPayReading, queued: MonthlyPlanDraft? = nil, territoryID: String? = nil) {
        self.product = product
        self.ways = ways
        self.reader = reader
        let plan = ways.monthly.value ?? MonthlyPlan()
        self.plan = plan
        let base = queued?.territoryID ?? territoryID ?? Self.firstTerritory(in: ways, plan: plan)
        self.territoryID = base
        chosen = queued.map { Set($0.prices.keys) } ?? (plan.isOffered ? plan.territoryIDs : ways.monthlyTerritoryIDs)
        isEverywhere = queued?.isEverywhere ?? (!plan.isOffered || plan.territoryIDs == ways.monthlyTerritoryIDs)
        startDay = queued?.startDay
        let today = plan.prices.filter { plan.territoryIDs.contains($0.key) }
            .mapValues { WaysToPayPoint(price: $0.price, pricePointID: $0.pricePointID) }
        kept = queued?.prices ?? today
        byHand = (queued?.prices ?? [:]).filter { queued?.setByHand.contains($0.key) == true }.mapValues(\.price)
        startingPrice = kept[base]?.price
        price = startingPrice
    }

    /// Germany, else the next big App Store it's sold in: the United States,
    /// where most prices are set, doesn't have it.
    static func firstTerritory(in ways: WaysToPay, plan: MonthlyPlan) -> String {
        let allowed = plan.isOffered ? plan.territoryIDs : ways.monthlyTerritoryIDs
        return WaysToPayText.shownFirst.first(where: allowed.contains) ?? allowed.min() ?? "DEU"
    }

    var isNew: Bool { !plan.isOffered }
    var currency: CurrencyFormat { WaysToPayText.currency(territoryID) }
    var yearly: Decimal { ways.prices[territoryID]?.price ?? 0 }

    // MARK: - Reading

    func load() async {
        guard ladders[territoryID] == nil, let year = ways.prices[territoryID] else { return }
        isLoading = true
        failure = nil
        defer { isLoading = false }
        do {
            try await ladders.merge(reader.monthlyPoints(for: product, yearly: [territoryID: year.pricePointID])) { $1 }
            if price == nil, let ladder = ladders[territoryID] { price = MonthlyPlanRule.start(yearly: yearly, in: ladder)?.customerPrice }
            await fill()
        } catch {
            fail(error)
        }
    }

    /// After a failure: whatever is still missing.
    func retry() async {
        if ladders[territoryID] == nil { await load() } else { await fill() }
    }

    /// The other countries' prices for `price`, from Apple's answer; read
    /// once per price.
    private func fill() async {
        guard let point = basePoint, let year = ways.prices[territoryID] else { return }
        isFilling = true
        failure = nil
        defer { if !Task.isCancelled { isFilling = false } }
        do {
            let answer: [String: WaysToPayPoint]
            if let known = equalized[point.pricePointID] {
                answer = known
            } else {
                answer = try await reader.monthlyPrices(from: point, yearlyPointID: year.pricePointID)
                equalized[point.pricePointID] = answer
            }
            let filler = MonthlyPriceFiller(territoryID: territoryID, price: point.price, yearly: ways.prices.mapValues(\.price), equalized: answer)
            let missing = filler.missing(in: ways.monthlyTerritoryIDs).filter { ladders[$0] == nil }
            if !missing.isEmpty {
                let yearlyPoints = missing.reduce(into: [:]) { $0[$1] = ways.prices[$1]?.pricePointID }
                try await ladders.merge(reader.monthlyPoints(for: product, yearly: yearlyPoints)) { $1 }
            }
            guard !Task.isCancelled else { return }
            filled = filler.prices(in: ways.monthlyTerritoryIDs, ladders: ladders)
        } catch {
            guard !Task.isCancelled else { return }
            fail(error)
        }
    }

    /// Waits for the prices of a change made a moment ago.
    func finishFilling() async {
        await fillTask?.value
    }

    private func fail(_ error: any Error) {
        failure = AppleErrorCopy(String(localized: "Apple’s monthly prices didn’t load.", comment: "kind:error"), error: error)
    }

    // MARK: - Editing

    /// Apple's points inside its rule, for the slider.
    var points: [PricePoint] {
        ladders[territoryID].map { MonthlyPlanRule.points(in: $0, yearly: yearly) } ?? []
    }

    /// As typed or dragged; the other countries follow a moment later.
    func setPrice(_ value: Decimal?) {
        guard value != price else { return }
        price = value
        fillTask?.cancel()
        guard basePoint != nil else { return }
        fillTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            await self?.fill()
        }
    }

    /// Return, or the field left: the price goes to Apple's closest one.
    func settlePrice() {
        guard let price, let nearest = nearest(to: price, in: territoryID) else { return }
        setPrice(nearest)
    }

    /// One other country's price, set apart from Apple's.
    func setPrice(_ value: Decimal?, in id: String) {
        guard id != territoryID else { return setPrice(value) }
        byHand[id] = value
    }

    /// Reads the country's points when they're needed, then rounds to one.
    func settlePrice(in id: String) async {
        guard id != territoryID else { return settlePrice() }
        guard byHand[id] != nil, let year = ways.prices[id] else { return }
        if ladders[id] == nil {
            do {
                try await ladders.merge(reader.monthlyPoints(for: product, yearly: [id: year.pricePointID])) { $1 }
            } catch {
                fail(error)
                return
            }
        }
        guard let value = byHand[id], let nearest = nearest(to: value, in: id) else { return }
        byHand[id] = nearest == automaticPoint(id)?.price ? nil : nearest
    }

    /// Whether 12 payments of a price stay inside Apple's rule there.
    func fits(_ price: Decimal, in id: String) -> Bool {
        ways.prices[id].map { MonthlyPlanRule.allows(price, yearly: $0.price) } ?? false
    }

    func choose(_ territoryIDs: Set<String>, isEverywhere: Bool) {
        chosen = isEverywhere ? ways.monthlyTerritoryIDs : territoryIDs.intersection(ways.monthlyTerritoryIDs)
        self.isEverywhere = isEverywhere
    }

    private func nearest(to value: Decimal, in id: String) -> Decimal? {
        guard let ladder = ladders[id], let year = ways.prices[id]?.price else { return nil }
        let allowed = MonthlyPlanRule.points(in: ladder, yearly: year)
        return allowed.min { ($0.customerPrice - value).magnitude < ($1.customerPrice - value).magnitude }?.customerPrice
    }

    // MARK: - Result

    private var basePoint: WaysToPayPoint? {
        guard let price else { return nil }
        if let kept = kept[territoryID], kept.price == price { return kept }
        return ladders[territoryID]?.point(at: price).flatMap(WaysToPayPoint.init)
    }

    /// Apple's price for the country, or the one it has while the price
    /// here stays.
    private func automaticPoint(_ id: String) -> WaysToPayPoint? {
        if price == startingPrice, let kept = kept[id], byHand[id] == nil { return kept }
        return filled[id]
    }

    /// The month's price in a country; nil while it's read, where it isn't
    /// offered, or when what's typed isn't one of Apple's.
    func point(in id: String) -> WaysToPayPoint? {
        guard id != territoryID else { return basePoint }
        guard let value = byHand[id] else { return automaticPoint(id) }
        if let kept = kept[id], kept.price == value { return kept }
        return ladders[id]?.point(at: value).flatMap(WaysToPayPoint.init)
    }

    /// Why it can't be added yet, in one sentence; nil when it can, or
    /// while prices are still on their way.
    var problem: String? {
        guard !chosen.isEmpty else { return String(localized: "Choose at least one country.", comment: "kind:error") }
        guard let price else {
            return isLoading ? nil : String(localized: "Set a price for each month.", comment: "kind:error")
        }
        if let problem = problem(price, in: territoryID) { return problem }
        for (id, value) in byHand.sorted(by: { $0.key < $1.key }) where chosen.contains(id) {
            if let problem = problem(value, in: id) { return "\(WaysToPayText.place(id)): \(problem)" }
        }
        return unpricedProblem
    }

    /// Apple has no price that fits a chosen country: it's left out on
    /// purpose, never by silence.
    private var unpricedProblem: String? {
        guard !isLoading, !isFilling, failure == nil, basePoint != nil else { return nil }
        let unpriced = chosen.filter { point(in: $0) == nil }.map(WaysToPayText.place).sorted()
        guard let first = unpriced.first else { return nil }
        return unpriced.count == 1
            ? String(localized: "Apple gave no monthly price for \(first). Set one, or take it out in Choose Countries….", comment: "kind:error")
            : String(
                localized: "Apple gave no monthly price for \(first) and \(unpriced.count - 1) more. Take them out in Choose Countries….",
                comment: "kind:error"
            )
    }

    private func problem(_ value: Decimal, in id: String) -> String? {
        let currency = WaysToPayText.currency(id)
        if let year = ways.prices[id]?.price, let problem = MonthlyPlanRule.problem(value, yearly: year, currency: currency) { return problem }
        guard ladders[id] != nil, point(in: id) == nil, let nearest = nearest(to: value, in: id) else { return nil }
        return String(
            localized: "Apple has no price of \(currency.format(value)). The closest is \(currency.format(nearest)).", comment: "kind:error"
        )
    }

    var canAdd: Bool { draft != nil && hasChanges }

    /// Every chosen country's price; nil while one is missing or wrong.
    var draft: MonthlyPlanDraft? {
        guard problem == nil, !isLoading, !isFilling, failure == nil, let base = basePoint else { return nil }
        var prices = chosen.reduce(into: [String: WaysToPayPoint]()) { $0[$1] = point(in: $1) }
        // The country the price is set in may not be a chosen one.
        if chosen.contains(territoryID) { prices[territoryID] = base }
        guard !prices.isEmpty else { return nil }
        return MonthlyPlanDraft(
            territoryID: prices[territoryID] == nil ? prices.keys.min() ?? territoryID : territoryID, prices: prices,
            setByHand: Set(byHand.keys).intersection(prices.keys), isEverywhere: isEverywhere, startDay: startDay
        )
    }

    /// Whether the draft differs from what App Store Connect has.
    var hasChanges: Bool {
        guard plan.isOffered else { return true }
        if chosen != plan.territoryIDs || price != plan.prices[territoryID]?.price { return true }
        return byHand.contains { plan.prices[$0.key]?.price != $0.value }
    }
}
