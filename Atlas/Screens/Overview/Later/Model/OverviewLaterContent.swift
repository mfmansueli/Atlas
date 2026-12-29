//
//  OverviewLaterContent.swift
//  Atlas
//

import Foundation

/// The lower list: what can help the app when there's time, or the grow
/// plan's steps in the plan's own order.
struct OverviewLaterContent: Hashable, Sendable {
    /// Rows before "Show N More", outside a plan.
    static let usualCount = 3

    var title: String
    var subtitle: String
    var rows: [OverviewRowContent]
    /// Shown before "Show N More": every step of a plan.
    var shownCount = Self.usualCount

    /// Nothing worth doing: the section is hidden.
    var isEmpty: Bool { rows.isEmpty }
}
