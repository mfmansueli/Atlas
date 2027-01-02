//
//  AnalyticsRate+Chart.swift
//  Atlas
//

import Foundation

extension AnalyticsRate {
    /// Charts draw small rates too, so the balloon over one says it's small.
    var chartNote: String? {
        guard isTooFew else { return nil }
        return String(localized: "Too few to tell: rates this small move by chance.", comment: "kind:hint · Analytics chart balloon")
    }
}
