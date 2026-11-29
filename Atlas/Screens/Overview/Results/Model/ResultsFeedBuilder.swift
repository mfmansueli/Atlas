//
//  ResultsFeedBuilder.swift
//  Atlas
//

import Foundation

/// Reads an app's pushes into Results (board 98): each change from the
/// day it went live, for 28 days, with its verdict and how sure, the other
/// changes that went live in the same days and, where it can be counted,
/// the places that didn't get it. Pure: the Overview and the tests give it
/// what it reads.
enum ResultsFeedBuilder {
    struct Input {
        var changes: [MeasuredChange]
        var dataset: AnalyticsDataset?
        var context: AnalyticsContext = .empty
        var appName: String
        var now: Date
        var calendar: Calendar = .current
        /// Changes the person kept.
        var kept: Set<MeasuredChange.ID> = []
        /// Changes with something to put back (`ResultRestorer.canRestore`).
        var restorable: Set<MeasuredChange.ID> = []
    }

    /// A final reading stays this long after day 28.
    static let finalShownDays = 14
    /// Below this |z|, a difference that could be chance reads Same.
    static let leaningZ = 1.0

    /// Undecided Worse first, then the newest push.
    static func entries(_ input: Input) -> [ResultEntry] {
        let entries = input.changes.compactMap { entry(for: $0, input: input) }
        return entries.sorted { lhs, rhs in
            if lhs.needsDecision != rhs.needsDecision { return lhs.needsDecision }
            if lhs.change.pushDate != rhs.change.pushDate { return lhs.change.pushDate > rhs.change.pushDate }
            return lhs.id < rhs.id
        }
    }

    static func entry(for change: MeasuredChange, input: Input) -> ResultEntry? {
        guard let version = change.waitingVersion else {
            let reading = ResultReading(live: change.date, now: input.now, calendar: input.calendar)
            guard reading.elapsed < ResultReading.window + finalShownDays else { return nil }
            return liveEntry(change, reading: reading, input: input)
        }
        let pushed = ResultReading.dayText(change.pushDate)
        let why = change.changeCount > 1
            ? String(
                localized: "Pushed \(pushed) with \(change.changeCount - 1) other changes; reading starts when they go live.",
                comment: "kind:description · Results row, waiting to go live"
            )
            : String(localized: "Pushed \(pushed); reading starts when it goes live.", comment: "kind:description · Results row, waiting to go live")
        return ResultEntry(change: change, stage: .waiting(version: version), verdict: .waitingToGoLive, title: change.title, why: why)
    }

    private static func liveEntry(_ change: MeasuredChange, reading: ResultReading, input: Input) -> ResultEntry {
        var entry = ResultEntry(change: change, stage: .live(reading), verdict: .tooEarly, title: title(of: change), why: "")
        entry.otherChanges = otherChanges(around: change, in: input.changes, calendar: input.calendar)
        entry.isKept = input.kept.contains(change.id)
        let since = ResultReading.dayText(change.date)
        if reading.isEarly {
            entry.why = change.kind == .prices && change.localeCodes.isEmpty
                ? String(localized: "Live since \(since); Atlas needs at least 7 days of downloads.", comment: "kind:description · Results row, too early")
                : String(localized: "Live since \(since); Atlas needs at least 7 days.", comment: "kind:description · Results row, too early")
            return entry
        }
        if change.kind == .prices {
            // Pricing → Results reads prices by country (board 101).
            entry.verdict = nil
            entry.why = String(localized: "Pricing → Results reads it country by country.", comment: "kind:description · Results row, a price")
            return entry
        }
        guard let dataset = input.dataset, let result = ChangeResult.make(change, dataset: dataset, context: input.context) else {
            entry.why = String(localized: "Apple’s reports for these days haven’t arrived yet.", comment: "kind:description · Results row")
            return entry
        }
        entry.result = result
        let (verdict, howSure) = verdict(for: result.main.comparison)
        entry.verdict = verdict
        entry.howSure = howSure
        guard let stage = change.stage else { return entry }
        if verdict == .tooFew {
            entry.why = String(localized: "Too few people saw the page in these days to tell.", comment: "kind:description · Results row, too few")
        } else {
            entry.title = ResultWords.title(
                metric: ResultWords.metric(stage, kind: change.kind), change: ResultWords.changeName(change.kind),
                before: result.main.before.fraction, after: result.main.after.fraction, verdict: verdict
            )
            entry.why = ResultWords.why(
                stage, kind: change.kind, before: result.main.before.text, after: result.main.after.text, appName: input.appName
            )
        }
        if let rates = comparison(result, dataset: dataset, context: input.context) {
            entry.comparison = String(
                localized: "Where \(ResultWords.plainName(change.kind)) didn’t change: \(rates.before.text) → \(rates.after.text)",
                comment: "kind:hint · Results row, the places without the change"
            )
        }
        entry.canRestore = verdict == .worse && !entry.isKept && input.restorable.contains(change.id)
        return entry
    }

    /// A price with one old and new value: "US price $4.99 → $1.99".
    private static func title(of change: MeasuredChange) -> String {
        guard change.kind == .prices, let old = change.oldValue, let new = change.newValue else { return change.title }
        return "\(change.title) \(old) → \(new)"
    }

    /// Better or Worse when the difference is real; leaning one way with
    /// Not very sure when it's |z| ≥ 1; else Same.
    static func verdict(for comparison: PeriodComparison) -> (Verdict, HowSure?) {
        switch comparison.outcome {
        case .tooFew: return (.tooFew, nil)
        case let .higher(confidence): return (.better, confidence.howSure)
        case let .lower(confidence): return (.worse, confidence.howSure)
        case .same:
            if comparison.zScore >= leaningZ { return (.better, .notVerySure) }
            if comparison.zScore <= -leaningZ { return (.worse, .notVerySure) }
            return (.same, .notVerySure)
        }
    }

    /// The other live changes in the 28 days before and after `change`,
    /// each counted (a push of 22 texts is 22).
    static func otherChanges(around change: MeasuredChange, in changes: [MeasuredChange], calendar: Calendar = .current) -> Int {
        let start = calendar.date(byAdding: .day, value: -ResultReading.window, to: calendar.startOfDay(for: change.date)) ?? change.date
        let end = calendar.date(byAdding: .day, value: ResultReading.window, to: calendar.startOfDay(for: change.date)) ?? change.date
        return changes.filter { $0.id != change.id && $0.isLive && $0.date >= start && $0.date < end }.reduce(0) { $0 + $1.changeCount }
    }

    /// The step's rate before and after where the change's languages aren't
    /// shown; nil when its languages aren't known or every place got it.
    static func comparison(
        _ result: ChangeResult, dataset: AnalyticsDataset, context: AnalyticsContext
    ) -> (before: AnalyticsRate, after: AnalyticsRate)? {
        guard let stage = result.change.stage else { return nil }
        let changed = context.territories(showing: result.change.localeCodes)
        let others = Set(dataset.engagement.map(\.territory)).subtracting(changed)
        guard !changed.isEmpty, !others.isEmpty else { return nil }
        let filter = FactFilter(territories: others, source: result.change.kind.source)
        let before = dataset.totals(in: result.before, filter: filter).rate(stage)
        let after = dataset.totals(in: result.after, filter: filter).rate(stage)
        guard before.measured != nil, after.measured != nil else { return nil }
        return (before, after)
    }
}
