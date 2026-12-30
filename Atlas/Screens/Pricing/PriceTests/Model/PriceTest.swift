//
//  PriceTest.swift
//  Atlas
//

import Foundation

/// One region paying a different price for 28 days (board 76), compared
/// with a region whose price stays the same. The test price is one push
/// and the return to the old price on day 28 another, once the test price
/// has started (`PriceTestReturn`); the verdict arrives once Apple's
/// reports cover the 28 days.
struct PriceTest: Identifiable, Hashable, Codable, Sendable {
    /// The same 28 days Results compares.
    static let days = 28

    var id: String
    var productID: String
    /// "Lumen Plus Annual", for titles where the product isn't loaded.
    var productName: String
    var region: TerritoryRegion
    var step: PriceTestStep
    /// Nil: No Comparison.
    var control: TerritoryRegion?
    /// A lower test price: people who pay it keep it afterward
    /// (`preserveCurrentPrice` on the way back). A raise never keeps it.
    var keepsTestPrice: Bool
    var countries: [PriceTestCountry]
    var state: PriceTestState
    /// The region's last 28 days when it was set up.
    var sample: SalesSignal
    var createdAt: Date
    /// The day Apple starts the test price (midnight GMT), usually the day
    /// after the push; nil while it waits in Review & Push.
    var startedOn: Date?
    /// When End Test was pushed.
    var endedOn: Date?
    var windows: PriceTestWindows?
    /// The assistant whose card set it up, e.g. "Claude Code".
    var suggestedBy: String?
    /// How far the old prices are. Nil in a test an earlier Atlas pushed:
    /// they went with its start.
    var wayBack: PriceTestReturn?

    /// "Europe price test".
    var title: String {
        String(localized: "\(region.title) price test", comment: "kind:title")
    }

    /// Where the last countries' day starts: midnight GMT plus this.
    private static let startSpread: TimeInterval = 12 * 3600

    /// Day 28's start: the 28 days are over, and the old prices come back
    /// when they were pushed.
    var endsOn: Date? {
        startedOn.flatMap { Calendar.gmtGregorian.date(byAdding: .day, value: Self.days, to: $0) }
    }

    /// The old prices' `startDate` as App Store Connect takes it.
    var returnDay: String? {
        endsOn.map { AnalyticsDay($0).iso }
    }

    /// Day 1 is the day the price starts; at most 28.
    func day(on today: Date) -> Int {
        guard let startedOn else { return 0 }
        let elapsed = PriceConfidenceText.days(from: startedOn, to: Calendar.gmtGregorian.startOfDay(for: today))
        return min(max(elapsed + 1, 1), Self.days)
    }

    /// The day the old prices are back: day 28, or later when they were
    /// pushed late. Nil until they're pushed.
    var returnsOn: Date? {
        switch wayBack {
        case nil: endsOn
        case let .scheduled(day): endsOn.map { max($0, day) } ?? day
        case .waiting, .offered: nil
        }
    }

    /// Queued, or pushed and the old prices aren't back: its region takes no
    /// other test and isn't a comparison.
    func isActive(on today: Date) -> Bool {
        state == .queued || holdsPrices(on: today)
    }

    /// Pushed, and the old prices aren't back: the region's prices are the
    /// test's, or will be on its first day.
    func holdsPrices(on today: Date) -> Bool {
        state == .running && (returnsOn.map { today < $0 } ?? true)
    }

    /// Whether Apple has started the test price.
    func hasStarted(on today: Date) -> Bool {
        startedOn.map { today >= $0 } ?? false
    }

    /// Time to add the old prices to Review & Push: the test price has
    /// started in every country, so Apple has room for another.
    func isReturnDue(at now: Date) -> Bool {
        guard state == .running, wayBack == .waiting, let startedOn else { return false }
        return now >= startedOn + Self.startSpread
    }

    var territoryIDs: Set<String> { Set(countries.map(\.territoryID)) }

    func country(_ territoryID: String) -> PriceTestCountry? {
        countries.first { $0.territoryID == territoryID }
    }

    /// The result, once the 28 days are read.
    var result: PriceTestResult? {
        windows.map(PriceTestEvaluator.result)
    }

    func phase(on today: Date) -> PriceTestPhase {
        switch state {
        case .queued: .queued
        case .endedEarly: .ended
        case .kept: .kept
        case .done: .done
        case .running: runningPhase(on: today)
        }
    }

    private func runningPhase(on today: Date) -> PriceTestPhase {
        if let startedOn, today < startedOn { return .starting(day: startedOn) }
        if endsOn.map({ today < $0 }) ?? true { return .running(day: day(on: today)) }
        return result.map(PriceTestPhase.ready) ?? .waitingForResult
    }
}
