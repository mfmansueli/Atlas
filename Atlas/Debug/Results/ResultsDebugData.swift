//
//  ResultsDebugData.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Alba's sample changes for the restore sheet and the notifications: the
/// new screenshots worse on day 12, a price too early, a final reading.
enum ResultsDebugData {
    static let appName = "Alba"
    /// Nov 28, 2026, at noon: day 12 for a change live on Nov 17.
    static let now = Date(timeIntervalSince1970: 1_795_867_200)

    static func day(_ offset: Int, from date: Date = now) -> Date {
        Calendar.current.date(byAdding: .day, value: offset, to: date) ?? date
    }

    static let screenshotsChange = MeasuredChange(
        id: "debug.screenshots", date: day(-11), kind: .screenshots, title: "New screenshots · English (U.S.)", localeCodes: ["en-US"],
        pushedAt: day(-13), versionID: "debug-1.2.1", changeCount: 8
    )

    /// 14% → 7% over 28 days before and 12 after.
    static var screenshotsResult: ChangeResult {
        let liveDay = AnalyticsDay(screenshotsChange.date)
        return ChangeResult(
            change: screenshotsChange,
            state: .measuring(day: 12, ends: day(17)),
            before: AnalyticsPeriod(ending: liveDay.adding(-1), length: 28),
            after: AnalyticsPeriod(first: liveDay, last: liveDay.adding(11)),
            main: ChangeResult.Side(
                title: screenshotsChange.stageTitle,
                before: AnalyticsStatistics.rate(count: 420, total: 3000),
                after: AnalyticsStatistics.rate(count: 91, total: 1300),
                comparison: AnalyticsStatistics.compare(count: 91, total: 1300, previousCount: 420, previousTotal: 3000)
            ),
            others: []
        )
    }

    static var screenshotsWorse: ResultEntry {
        ResultEntry(
            change: screenshotsChange, stage: .live(ResultReading(live: screenshotsChange.date, now: now)), verdict: .worse, howSure: .notVerySure,
            title: "Search taps halved since the new screenshots", why: "14% → 7% of people who saw Alba in search opened its page.",
            otherChanges: 290, comparison: "Where screenshots didn’t change: 4% → 4%", canRestore: true, result: screenshotsResult
        )
    }

    static var priceEarly: ResultEntry {
        var change = MeasuredChange(id: "debug.price", date: day(1), kind: .prices, title: "US price", localeCodes: [])
        change.oldValue = "$4.99"
        change.newValue = "$1.99"
        return ResultsFeedBuilder.entry(for: change, input: input(now: day(1)))!
    }

    static var screenshotsFinal: ResultEntry {
        var entry = screenshotsWorse
        entry.change.id = "debug.screenshots.final"
        entry.change.date = day(-27)
        entry.stage = .live(ResultReading(live: entry.change.date, now: now))
        entry.howSure = .fairlySure
        entry.otherChanges = 312
        return entry
    }

    static func input(now: Date) -> ResultsFeedBuilder.Input {
        ResultsFeedBuilder.Input(changes: [], appName: appName, now: now)
    }

    /// The three notifications: a first reading, a final one, a price.
    static var notices: [ResultNotice] {
        var first = screenshotsWorse
        first.stage = .live(ResultReading(live: first.change.date, now: day(7, from: first.change.date)))
        var price = priceEarly
        price.verdict = nil
        let priceReading = ResultReading(live: price.change.date, now: day(7, from: price.change.date))
        return [
            ResultNotice.make(first, kind: .first, reading: first.reading!, appName: appName),
            ResultNotice.make(screenshotsFinal, kind: .final, reading: screenshotsFinal.reading!, appName: appName),
            ResultNotice.make(price, kind: .first, reading: priceReading, appName: appName),
        ].compactMap(\.self)
    }
}
#endif
