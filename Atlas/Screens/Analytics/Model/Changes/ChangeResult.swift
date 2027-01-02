//
//  ChangeResult.swift
//  Atlas
//

import Foundation

/// A change's before and after on the step it should move.
struct ChangeResult: Hashable, Sendable {
    /// One step's two sides: two rates, or, for how often search showed
    /// the app, two counts (`reach`, with the rates missing).
    struct Side: Hashable, Sendable {
        var title: String
        var before: AnalyticsRate = .missing
        var after: AnalyticsRate = .missing
        var comparison: PeriodComparison
        var reach: ChangeReach?
        /// The smallest change 28 days could show; nil when none would.
        var smallest: SmallestChange?
        /// What it's counted over, a week: page views for downloads, times
        /// shown for the search text. Nil when it isn't known.
        var perWeek: Double?
        /// Downloads per page view over days that don't all say which
        /// downloads opened the page: unknown, not too few.
        var isUnknown = false

        /// "1.9% → 2.3%", "410 → 620 a week".
        var beforeAfterText: String { reach?.text ?? "\(before.text) → \(after.text)" }

        /// "Better · sure", "Too few to tell", "No data" when it's unknown.
        var verdictText: String {
            isUnknown ? ChangeStatus.noData.title : comparison.outcome.verdict
        }

        /// "+0.4 pt", "+51%", or "" when it can't be told.
        var differenceText: String { reach?.changeText ?? comparison.pointsText }

        /// Now ÷ before; nil without a before.
        var ratio: Double? {
            if let reach { return reach.comparison.ratio }
            guard let before = before.fraction, let after = after.fraction, before > 0 else { return nil }
            return after / before
        }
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

    /// Why a side's rate is a dash; nil when every side is known.
    var unknownText: String? {
        ([main] + others).contains(where: \.isUnknown) ? EngagementInputs.incompleteText : nil
    }

    /// The pill in the list: "Better · sure", "Day 20 of 28"…
    var statusText: String {
        switch state {
        case let .measuring(day, _): String(localized: "Day \(day) of \(ResultsEvaluator.windowDays)")
        case .noBefore: String(localized: "No data before it")
        case .final: main.verdictText
        }
    }

    /// "1.9% → 2.3%", "410 → 620 a week".
    var beforeAfterText: String { main.beforeAfterText }

    /// 28 days have passed and Apple has finished them.
    var isFinal: Bool { state == .final }

    /// Nothing can be said yet: the days aren't over, and what's there
    /// could be chance.
    var isTooEarly: Bool {
        guard case .measuring = state else { return false }
        return !main.comparison.outcome.isReal
    }
}
