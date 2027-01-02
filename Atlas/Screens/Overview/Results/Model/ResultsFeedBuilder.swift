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
                ? String(localized: "On the App Store since \(since); Atlas needs at least 7 days of downloads.", comment: "kind:description · Results row, too early")
                : String(localized: "On the App Store since \(since); Atlas needs at least 7 days.", comment: "kind:description · Results row, too early")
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
        read(result, into: &entry, input: input, dataset: dataset)
        return entry
    }

    /// The verdict, the row's words and the way back, from a result.
    private static func read(_ result: ChangeResult, into entry: inout ResultEntry, input: Input, dataset: AnalyticsDataset) {
        let change = entry.change
        entry.result = result
        // Days an older Atlas read say nothing yet: unknown, not too few.
        if result.main.isUnknown, let unknown = result.unknownText {
            entry.why = unknown
            return
        }
        let (verdict, howSure) = verdict(for: result.main.comparison, isFinal: result.isFinal)
        entry.verdict = verdict
        entry.howSure = howSure
        let limit = ResultWords.limit(result.main, stage: change.stage)
        switch verdict {
        case .tooEarly:
            entry.title = ResultWords.tooEarlyTitle(change.kind)
            entry.why = limit ?? String(localized: "Too few people yet to tell.", comment: "kind:notification-body · Results, day 8")
        case .tooFew:
            entry.why = limit ?? String(localized: "Too few people saw the page in these days to tell.", comment: "kind:description · Results row, too few")
        default:
            entry.title = ResultWords.title(result.main, change: change, verdict: verdict)
            entry.why = ResultWords.why(result.main, change: change, appName: input.appName)
            if verdict == .same, result.main.smallest?.isLarge ?? true, let limit { entry.why = limit }
        }
        entry.comparison = comparisonText(result, dataset: dataset, context: input.context)
        entry.canRestore = verdict == .worse && !entry.isKept && input.restorable.contains(change.id)
    }

    /// "Where screenshots didn’t change: 4% → 4%", or times a week for the
    /// search text.
    private static func comparisonText(_ result: ChangeResult, dataset: AnalyticsDataset, context: AnalyticsContext) -> String? {
        let name = ResultWords.plainName(result.change.kind)
        let numbers: String
        if result.main.reach != nil {
            guard let elsewhere = result.main.reach?.elsewhere else { return nil }
            numbers = elsewhere.text
        } else {
            guard let rates = comparison(result, dataset: dataset, context: context) else { return nil }
            numbers = "\(rates.before.text) → \(rates.after.text)"
        }
        return String(localized: "Where \(name) didn’t change: \(numbers)", comment: "kind:hint · Results row, the places without the change")
    }

    /// A price with one old and new value: "US price $4.99 → $1.99".
    private static func title(of change: MeasuredChange) -> String {
        guard change.kind == .prices, let old = change.oldValue, let new = change.newValue else { return change.title }
        return "\(change.title) \(old) → \(new)"
    }

    /// Better or Worse only when the difference is real, on any day. One
    /// that could be chance is Too early until the 28 days are over, then
    /// Same (or Too few): a lean isn't a reason to go back.
    static func verdict(for comparison: PeriodComparison, isFinal: Bool) -> (Verdict, HowSure?) {
        switch comparison.outcome {
        case let .higher(confidence): (.better, confidence.howSure)
        case let .lower(confidence): (.worse, confidence.howSure)
        case .tooFew: (isFinal ? .tooFew : .tooEarly, nil)
        case .same: isFinal ? (.same, .notVerySure) : (.tooEarly, nil)
        }
    }

    /// The other live changes in the 28 days before and after `change`,
    /// each counted (a push of 22 texts is 22).
    static func otherChanges(around change: MeasuredChange, in changes: [MeasuredChange], calendar: Calendar = .current) -> Int {
        let start = calendar.date(byAdding: .day, value: -ResultReading.window, to: calendar.startOfDay(for: change.date)) ?? change.date
        let end = calendar.date(byAdding: .day, value: ResultReading.window, to: calendar.startOfDay(for: change.date)) ?? change.date
        return changes.filter { $0.id != change.id && $0.isLive && $0.date >= start && $0.date < end }.reduce(0) { $0 + $1.changeCount }
    }

    /// The step's rate before and after where nobody can be shown the
    /// change's languages; nil when they aren't known or every place got it.
    static func comparison(
        _ result: ChangeResult, dataset: AnalyticsDataset, context: AnalyticsContext
    ) -> (before: AnalyticsRate, after: AnalyticsRate)? {
        guard let stage = result.change.stage else { return nil }
        let others = context.territories(without: result.change.localeCodes).intersection(dataset.engagement.map(\.territory))
        guard !others.isEmpty else { return nil }
        let filter = FactFilter(territories: others, source: result.change.kind.source)
        let before = dataset.totals(in: result.before, filter: filter).rate(stage)
        let after = dataset.totals(in: result.after, filter: filter).rate(stage)
        guard before.measured != nil, after.measured != nil else { return nil }
        return (before, after)
    }
}
