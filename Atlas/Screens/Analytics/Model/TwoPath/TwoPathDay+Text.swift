//
//  TwoPathDay+Text.swift
//  Atlas
//

import Foundation

/// The words of the balloon over one bar of "Downloads per day".
extension TwoPathDay {
    /// "97 downloads".
    var totalText: String {
        switch total {
        case 0: String(localized: "No downloads", comment: "kind:label · Analytics chart, one day")
        case 1: String(localized: "1 download", comment: "kind:accessibility-value · Analytics, Links")
        default: String(localized: "\(AnalyticsText.count(total)) downloads", comment: "kind:card-summary · Analytics strip, Links, after the count")
        }
    }

    /// Whether the balloon splits the day into its two ways.
    var showsWays: Bool { total > 0 && saysWhichWay }

    /// Why a day has no split, or why a hatched one looks low.
    var note: String? {
        if total > 0, !saysWhichWay {
            return String(
                localized: "Atlas can’t tell who opened the page first on this day.",
                comment: "kind:hint · Analytics chart, a day read before the split"
            )
        }
        guard isArriving else { return nil }
        return String(localized: "Apple can still add to this day.", comment: "kind:hint · Analytics chart balloon, a day still arriving")
    }
}
