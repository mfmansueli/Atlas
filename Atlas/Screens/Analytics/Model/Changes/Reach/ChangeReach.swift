//
//  ChangeReach.swift
//  Atlas
//

import Foundation

/// How often search showed the app before and after a change: a count, not
/// a share. New keywords can show the app to more people who care less,
/// which lowers the share who open the page while the change worked.
struct ChangeReach: Hashable, Sendable {
    /// One side: how often it was shown, over the days Apple has numbers for.
    struct Shown: Hashable, Sendable {
        var count: Int
        var days: Int

        var perWeek: Double { days > 0 ? Double(count) / Double(days) * 7 : 0 }

        /// "410", a week; "under 1" for less.
        var text: String {
            perWeek > 0 && perWeek < 1
                ? String(localized: "under 1", comment: "kind:other · Results, times a week, less than once")
                : AnalyticsText.count(Int(perWeek.rounded()))
        }
    }

    var before: Shown
    var after: Shown
    /// The same days in the countries that can't show the changed
    /// languages; nil when every country got the change, or too few saw it.
    var elsewhere: Elsewhere?
    /// Whether `comparison` is against `elsewhere`, not only against before.
    var isAgainstElsewhere = false
    /// The test: per day, and net of `elsewhere` when it's used.
    var comparison: CountComparison

    struct Elsewhere: Hashable, Sendable {
        var before: Shown
        var after: Shown

        /// "1,200 → 1,180 a week".
        var text: String { ChangeReach.text(before, after) }
    }

    /// "410 → 620 a week".
    var text: String { Self.text(before, after) }

    static func text(_ before: Shown, _ after: Shown) -> String {
        String(localized: "\(before.text) → \(after.text) a week", comment: "kind:label · Results, how often search showed the app, before and after")
    }

    /// "+51%", net of the countries without the change when they're used.
    var changeText: String { comparison.changeText ?? "" }
}
