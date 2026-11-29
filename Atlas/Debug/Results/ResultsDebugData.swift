//
//  ResultsDebugData.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Board 98's sample Results for Alba (and Lumen's larger list), in the
/// board's words: the new screenshots worse on day 12, a subtitle waiting
/// for 1.2.2, a price too early, final readings.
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

    static var screenshotsSeries: ResultSeries {
        let result = screenshotsResult
        let days = result.before.days + result.after.days
        let points = days.enumerated().map { index, day in
            let base = index < result.before.length ? 0.14 : 0.07
            return FunnelChartPoint(day: day, value: base + Double((index * 7) % 5 - 2) * 0.004)
        }
        let comparison = days.enumerated().map { index, day in
            FunnelChartPoint(day: day, value: 0.04 + Double((index * 3) % 5 - 2) * 0.002)
        }
        let chart = ChangeChart(stage: .pageViews, points: points, changeDay: AnalyticsDay(screenshotsChange.date), afterStart: result.before.length)
        return ResultSeries(chart: chart, comparison: comparison)
    }

    static var screenshotsWorse: ResultEntry {
        ResultEntry(
            change: screenshotsChange, stage: .live(ResultReading(live: screenshotsChange.date, now: now)), verdict: .worse, howSure: .notVerySure,
            title: "Search taps halved since the new screenshots", why: "14% → 7% of people who saw Alba in search opened its page.",
            otherChanges: 290, comparison: "Where screenshots didn’t change: 4% → 4%", canRestore: true, result: screenshotsResult
        )
    }

    static var subtitleWaiting: ResultEntry {
        var change = MeasuredChange(
            id: "debug.subtitle", date: day(1), kind: .searchText, title: "New subtitle · English (U.S.)", localeCodes: ["en-US"]
        )
        change.waitingVersion = "1.2.2"
        change.changeCount = 4
        return ResultsFeedBuilder.entry(for: change, input: input(now: day(1)))!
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

    /// Alba's feed: worse first, then the newest push.
    static var entries: [ResultEntry] { [screenshotsWorse, subtitleWaiting, priceEarly] }

    /// Lumen's four, each a final reading or on its way.
    static var bigEntries: [ResultEntry] {
        func live(_ id: String, _ kind: ChangeKind, title: String, days: Int) -> MeasuredChange {
            MeasuredChange(id: id, date: day(-days), kind: kind, title: title, localeCodes: ["en-US"])
        }
        let better = live("debug.big.better", .searchText, title: "New subtitle · English (U.S.)", days: 30)
        let worse = live("debug.big.worse", .pageText, title: "New description · English (U.S.)", days: 27)
        let same = live("debug.big.same", .inAppTexts, title: "Paywall text · 4 texts", days: 20)
        let early = live("debug.big.early", .screenshots, title: "New screenshots · 6 languages", days: 3)
        return [
            ResultEntry(
                change: worse, stage: .live(ResultReading(live: worse.date, now: now)), verdict: .worse, howSure: .fairlySure,
                title: "Downloads went down since the new page text", why: "31% → 26% of people who opened the page downloaded Lumen.",
                otherChanges: 12, canRestore: true
            ),
            ResultEntry(
                change: better, stage: .live(ResultReading(live: better.date, now: now)), verdict: .better, howSure: .sure,
                title: "Search taps went up since the new search text", why: "3.1% → 4.2% of people who saw Lumen in search opened its page.",
                otherChanges: 4
            ),
            ResultEntry(
                change: same, stage: .live(ResultReading(live: same.date, now: now)), verdict: .same, howSure: .notVerySure,
                title: "Trials held steady since the new paywall text", why: "8.0% → 8.2% of downloads started a free trial."
            ),
            ResultEntry(
                change: early, stage: .live(ResultReading(live: early.date, now: now)), verdict: .tooEarly,
                title: early.title, why: "Live since \(ResultReading.dayText(early.date)); Atlas needs at least 7 days."
            ),
        ]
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
