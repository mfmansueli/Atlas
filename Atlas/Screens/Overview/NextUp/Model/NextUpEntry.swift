//
//  NextUpEntry.swift
//  Atlas
//

import Foundation

/// One thing worth doing, as every place that lists it shows it: the
/// Overview's row, in its words, and the menu bar's line.
struct NextUpEntry: Identifiable, Hashable, Sendable {
    var impact: NextUpImpact
    /// When it appeared: the newest comes first inside its impact.
    var date: Date
    /// The row's id is stable across reads: "blocker.1.2.2",
    /// "suggestions.locale.pt-BR".
    var row: OverviewRowContent
    /// The menu bar's second line: "$4.99 → $1.99 · you made it 6 days ago".
    var menuDetail: String
    /// It's done, and only has to be sent: first inside its impact.
    var isMade = false

    var id: String { row.id }
    var title: String { row.title }

    /// The menu bar's icon.
    var systemImage: String {
        if case let .symbol(name) = row.lead { return name }
        return "sparkles"
    }

    /// Where the menu bar's line opens Atlas.
    func destination(appID: StoreApp.ID) -> BackgroundDestination {
        (row.detail?.action ?? row.action)?.destination(appID: appID) ?? .section(.overview, appID: appID)
    }
}
