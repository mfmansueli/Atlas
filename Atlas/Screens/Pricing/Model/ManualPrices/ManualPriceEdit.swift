//
//  ManualPriceEdit.swift
//  Atlas
//

import Foundation

/// What a change does to one country in a price schedule: everything set by
/// hand there before it, and everything after.
struct ManualPriceEdit: Codable, Hashable, Sendable {
    var territoryID: String
    var before: [ManualPrice]
    var after: [ManualPrice]

    /// Only what was set for later goes: today's price stays.
    var keepsToday: Bool {
        let current = before.first { $0.startDay == nil }?.pricePointID
        return after.allSatisfy { $0.startDay == nil } && after.first?.pricePointID == current
    }

    var reversed: ManualPriceEdit {
        ManualPriceEdit(territoryID: territoryID, before: after, after: before)
    }
}
