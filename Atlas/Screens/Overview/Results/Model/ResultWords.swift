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
        case .impressions: String(localized: "Impressions", comment: "kind:other · Results title, the number that moved")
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
