//
//  MeasuredChange.swift
//  Atlas
//

import Foundation

/// One thing pushed from Atlas, as Analytics marks it on the
/// timeline and measures it: 28 days before against 28 days after, from
/// the day it went live (`ChangeLiveDates`), which is the push for
/// everything a version doesn't hold.
struct MeasuredChange: Hashable, Sendable, Identifiable {
    var id: String
    /// The day it went live: its version's, else the push's.
    var date: Date
    var kind: ChangeKind
    /// "Subtitle · English (U.S.)", "Screenshots · 8 languages".
    var title: String
    /// The store page languages it changed.
    var localeCodes: [String]
    /// One text's old and new value, when the push changed just one.
    var oldValue: String?
    var newValue: String?
    /// When it was pushed; nil when it's `date`.
    var pushedAt: Date?
    /// The version that took it to App Review, for a version's texts and
    /// screenshots.
    var versionID: String?
    /// "1.2.2" while that version is still on its way: the change isn't
    /// live, so nothing is read yet.
    var waitingVersion: String?
    /// The changes (or screenshots) it stands for.
    var changeCount = 1
    /// The push it came from, for Restore.
    var recordID: PushRecord.ID?

    /// Live on the App Store, so its 28 days are counting.
    var isLive: Bool { waitingVersion == nil }
    /// The push's day, or the live one when they're the same.
    var pushDate: Date { pushedAt ?? date }

    var day: AnalyticsDay { AnalyticsDay(date) }
    var stage: FunnelStage? { kind.stage }
    /// The chip on the timeline.
    var shortTitle: String {
        switch kind {
        case .searchText, .pageText: String(localized: "Store Page")
        case .screenshots: String(localized: "Screenshots")
        case .prices: String(localized: "Prices")
        case .inAppTexts: String(localized: "Paywall")
        }
    }

    /// "Times shown in search", "Tap-through from search"…
    var stageTitle: String {
        switch kind {
        case .searchText: String(localized: "Times shown in search", comment: "kind:label · After Changes, what a new name, subtitle or keywords should move")
        case .screenshots: String(localized: "Tap-through from search", comment: "kind:label · After Changes, what new screenshots should move")
        case .prices: String(localized: "Starts and proceeds, per country")
        default: stage?.rateTitle ?? ""
        }
    }
}
