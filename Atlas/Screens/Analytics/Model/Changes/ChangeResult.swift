//
//  ChangeResult.swift
//  Atlas
//

import Foundation

/// A change's before and after on the step it should move.
struct ChangeResult: Hashable, Sendable {
    /// One step's two sides.
    struct Side: Hashable, Sendable {
        var title: String
        var before: AnalyticsRate
        var after: AnalyticsRate
        var comparison: PeriodComparison
    }

    enum State: Hashable, Sendable {
        /// 28 days have passed, and Apple has finished them.
        case final
        /// Day `day` of 28, counting only the days Apple has finished;
        /// final on `ends`, three days after the 28th.
        case measuring(day: Int, ends: Date)
        /// Apple's data doesn't reach back before the change.
        case noBefore
    }

    /// How much of the 28 days before the change Apple's data covers.
    enum BeforeCoverage: Hashable, Sendable {
        case full
        /// The data starts `days` days before the change.
        case partial(days: Int)
        case none
    }

    var change: MeasuredChange
    var state: State
    /// The days before that were measured: up to 28, fewer when the data
    /// starts later.
    var before: AnalyticsPeriod
    var after: AnalyticsPeriod
    var main: Side
    var others: [Side]
    /// Days of data in `before`; 0 with none.
    var beforeDays = ResultsEvaluator.windowDays

    var isTooFew: Bool { main.comparison.outcome == .tooFew }

    var beforeCoverage: BeforeCoverage {
        if beforeDays <= 0 { return .none }
        return beforeDays < ResultsEvaluator.windowDays ? .partial(days: beforeDays) : .full
    }

    /// The line under a result whose before side is short: nil with all 28
    /// days.
    var partialBeforeText: String? {
        guard case let .partial(days) = beforeCoverage else { return nil }
        return String(
            localized: "Apple’s data starts \(days) days before the push, not \(ResultsEvaluator.windowDays): a rougher before.",
            comment: "kind:hint · After Changes"
        )
    }

    /// The pill in the list: "Better · sure", "Day 20 of 28"…
    var statusText: String {
        switch state {
        case let .measuring(day, _): String(localized: "Day \(day) of \(ResultsEvaluator.windowDays)")
        case .noBefore: String(localized: "No data before it")
        case .final: main.comparison.outcome.verdict
        }
    }

    /// "1.9% → 2.3%".
    var beforeAfterText: String { "\(main.before.text) → \(main.after.text)" }
}
