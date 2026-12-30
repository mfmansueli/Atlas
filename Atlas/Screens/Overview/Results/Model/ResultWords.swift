//
//  ResultWords.swift
//  Atlas
//

import Foundation

/// How a change and its numbers are named: “Page opens from search halved
/// since the new screenshots”, “14% → 7% of people who saw Alba in
/// search opened its page.”
enum ResultWords {
    /// "the new screenshots", "the new search text".
    static func changeName(_ kind: ChangeKind) -> String {
        switch kind {
        case .searchText: String(localized: "the new search text", comment: "kind:other · Results, after “since”")
        case .pageText: String(localized: "the new page text", comment: "kind:other · Results, after “since”")
        case .screenshots: String(localized: "the new screenshots", comment: "kind:other · Results, after “since”")
        case .prices: String(localized: "the new prices", comment: "kind:other · Results, after “since”")
        case .inAppTexts: String(localized: "the new paywall text", comment: "kind:other · Results, after “since”")
        }
    }

    /// "new screenshots", for a notification's title.
    static func newName(_ kind: ChangeKind) -> String {
        switch kind {
        case .searchText: String(localized: "new search text", comment: "kind:other · Results notification, after “First reading:”")
        case .pageText: String(localized: "new page text", comment: "kind:other · Results notification, after “First reading:”")
        case .screenshots: String(localized: "new screenshots", comment: "kind:other · Results notification, after “First reading:”")
        case .prices: String(localized: "new prices", comment: "kind:other · Results notification, after “First reading:”")
        case .inAppTexts: String(localized: "new paywall text", comment: "kind:other · Results notification, after “First reading:”")
        }
    }

    /// "screenshots", "search text": what other places didn't get.
    static func plainName(_ kind: ChangeKind) -> String {
        switch kind {
        case .searchText: String(localized: "search text", comment: "kind:other · Results, “Where … didn’t change”")
        case .pageText: String(localized: "page text", comment: "kind:other · Results, “Where … didn’t change”")
        case .screenshots: String(localized: "screenshots", comment: "kind:other · Results, “Where … didn’t change”")
        case .prices: String(localized: "prices", comment: "kind:other · Results, “Where … didn’t change”")
        case .inAppTexts: String(localized: "paywall text", comment: "kind:other · Results, “Where … didn’t change”")
        }
    }

    /// "Page opens from search", "Page opens", "Downloads"…
    static func metric(_ stage: FunnelStage, kind: ChangeKind) -> String {
        switch stage {
        case .pageViews where kind == .searchText || kind == .screenshots:
            String(localized: "Page opens from search", comment: "kind:other · Results title, the number that moved")
        case .pageViews: String(localized: "Page opens", comment: "kind:other · Results title, the number that moved")
        case .downloads: String(localized: "Downloads", comment: "kind:other · Results title, the number that moved")
        case .trials: String(localized: "Trials", comment: "kind:other · Results title, the number that moved")
        case .paid: String(localized: "Paid plans", comment: "kind:other · Results title, the number that moved")
        case .impressions where kind == .searchText:
            String(localized: "Search impressions", comment: "kind:other · Results notification, how often search showed the app")
        case .impressions: String(localized: "Impressions", comment: "kind:other · Results title, the number that moved")
        }
    }

    /// The row's title for a finished or real reading of `side`: "Page
    /// opens from search halved since the new screenshots", "Search shows
    /// your app more often".
    static func title(_ side: ChangeResult.Side, change: MeasuredChange, verdict: Verdict) -> String {
        // The same number again, with too little traffic to see a normal
        // change, isn't "held steady".
        if verdict == .same, side.smallest?.isLarge ?? true {
            return String(localized: "No clear change since \(changeName(change.kind))", comment: "kind:title · Results row, too little traffic to see a change")
        }
        guard side.reach == nil else { return reachTitle(verdict, ratio: side.ratio) }
        return title(
            metric: change.stage.map { metric($0, kind: change.kind) } ?? change.shortTitle, change: changeName(change.kind),
            before: side.before.fraction, after: side.after.fraction, verdict: verdict
        )
    }

    /// "Search shows your app twice as often".
    private static func reachTitle(_ verdict: Verdict, ratio: Double?) -> String {
        switch verdict {
        case .better where (ratio ?? 1) >= 1.9:
            String(localized: "Search shows your app twice as often", comment: "kind:title · Results row, a new search text")
        case .better: String(localized: "Search shows your app more often", comment: "kind:title · Results row, a new search text")
        case .worse where (ratio ?? 1) <= 0.55:
            String(localized: "Search shows your app half as often", comment: "kind:title · Results row, a new search text")
        case .worse: String(localized: "Search shows your app less often", comment: "kind:title · Results row, a new search text")
        default: String(localized: "Search shows your app as often as before", comment: "kind:title · Results row, a new search text")
        }
    }

    /// The numbers under the title: the rates, or "Shown 620 times a week
    /// in search, against 410 before the new search text."
    static func why(_ side: ChangeResult.Side, change: MeasuredChange, appName: String) -> String {
        if let reach = side.reach {
            return String(
                localized: "Shown \(reach.after.text) times a week in search, against \(reach.before.text) before \(changeName(change.kind)).",
                comment: "kind:description · Results row, a new search text"
            )
        }
        guard let stage = change.stage else { return "" }
        return why(stage, kind: change.kind, before: side.before.text, after: side.after.text, appName: appName)
    }

    /// "Too early to judge the new page text".
    static func tooEarlyTitle(_ kind: ChangeKind) -> String {
        String(localized: "Too early to judge \(changeName(kind))", comment: "kind:title · Results row, the days so far can’t tell")
    }

    /// What could be seen at this traffic: "At 60 page views a week, only a
    /// change of about 1.8× would show in 28 days."
    static func limit(_ side: ChangeResult.Side, stage: FunnelStage?) -> String? {
        guard let stage, let perWeek = side.perWeek else { return nil }
        let traffic = traffic(stage, perWeek: perWeek)
        guard let smallest = side.smallest else {
            return String(
                localized: "At \(traffic), \(ResultReading.window) days are too few to tell.", comment: "kind:description · Results row, no change could be seen"
            )
        }
        return String(
            localized: "At \(traffic), only \(smallest.text) would show in \(ResultReading.window) days.",
            comment: "kind:description · Results row, the smallest change that could be seen"
        )
    }

    /// "60 page views a week": what `stage` is counted over.
    private static func traffic(_ stage: FunnelStage, perWeek: Double) -> String {
        let count = AnalyticsText.count(Int(perWeek.rounded()))
        return switch stage {
        case .impressions: String(localized: "\(count) search impressions a week", comment: "kind:other · Results, today’s traffic")
        case .pageViews: String(localized: "\(count) impressions a week", comment: "kind:other · Results, today’s traffic")
        case .downloads: String(localized: "\(count) page views a week", comment: "kind:other · Results, today’s traffic")
        case .trials: String(localized: "\(count) downloads a week", comment: "kind:other · Results, today’s traffic")
        case .paid: String(localized: "\(count) free trials a week", comment: "kind:other · Results, today’s traffic")
        }
    }

    /// "Page opens from search halved since the new screenshots".
    static func title(metric: String, change: String, before: Double?, after: Double?, verdict: Verdict) -> String {
        let ratio = before.flatMap { before in after.map { before > 0 ? $0 / before : 1 } } ?? 1
        switch verdict {
        case .worse where ratio <= 0.55:
            return String(localized: "\(metric) halved since \(change)", comment: "kind:title · Results row")
        case .better where ratio >= 1.9:
            return String(localized: "\(metric) doubled since \(change)", comment: "kind:title · Results row")
        case .worse:
            return String(localized: "\(metric) went down since \(change)", comment: "kind:title · Results row")
        case .better:
            return String(localized: "\(metric) went up since \(change)", comment: "kind:title · Results row")
        default:
            return String(localized: "\(metric) held steady since \(change)", comment: "kind:title · Results row")
        }
    }

    /// "14% → 7% of people who saw Alba in search opened its page."
    static func why(_ stage: FunnelStage, kind: ChangeKind, before: String, after: String, appName: String) -> String {
        switch stage {
        case .pageViews where kind == .searchText || kind == .screenshots:
            String(localized: "\(before) → \(after) of people who saw \(appName) in search opened its page.", comment: "kind:description · Results row")
        case .pageViews, .impressions:
            String(localized: "\(before) → \(after) of people who saw \(appName) opened its page.", comment: "kind:description · Results row")
        case .downloads:
            String(localized: "\(before) → \(after) of people who opened the page downloaded \(appName).", comment: "kind:description · Results row")
        case .trials:
            String(localized: "\(before) → \(after) of downloads started a free trial.", comment: "kind:description · Results row")
        case .paid:
            String(localized: "\(before) → \(after) of free trials became paid plans.", comment: "kind:description · Results row")
        }
    }
}
