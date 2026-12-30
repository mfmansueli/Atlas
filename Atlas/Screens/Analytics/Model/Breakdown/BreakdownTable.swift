//
//  BreakdownTable.swift
//  Atlas
//

import Foundation

/// Break It Down for one dimension and period.
struct BreakdownTable: Hashable, Sendable {
    var dimension: BreakdownDimension
    var period: AnalyticsPeriod
    /// The whole app in the period: the averages rows are compared with.
    var totals: FunnelTotals
    var rows: [BreakdownRow]
    /// The whole app's subscribers and after-download numbers, when Apple's
    /// newer reports split this dimension.
    var subscribers: SubscriberCounts?
    var afterDownload: AfterDownloadNumbers?
    /// What's said once under the table: Apple's privacy threshold, how
    /// languages are derived, what isn't split this way.
    var footer: String
    /// The month or week shown instead of the chosen days, when Apple's
    /// daily files hold too little (`periodInstead`); `period` is its days.
    var instead: PeriodNumbers?
    /// By territory, the territories the person left out (board 96): their
    /// own numbers, greyed under the table, in no total.
    var leftOut: [BreakdownRow] = []

    func row(_ id: BreakdownRow.ID?) -> BreakdownRow? {
        rows.first { $0.id == id }
    }

    func sorted(by column: BreakdownColumn, ascending: Bool) -> [BreakdownRow] {
        if column == .name {
            let wanted: ComparisonResult = ascending ? .orderedAscending : .orderedDescending
            return rows.sorted { $0.name.localizedStandardCompare($1.name) == wanted }
        }
        return rows.sorted { lhs, rhs in
            switch (lhs.sortValue(column), rhs.sortValue(column)) {
            case let (left?, right?): left == right ? isFirst(lhs, rhs) : (ascending ? left < right : left > right)
            case (_?, nil): true
            case (nil, _?): false
            case (nil, nil): isFirst(lhs, rhs)
            }
        }
    }

    /// Rows with the same value: more page views first, then by name.
    /// Links from websites and apps have no impressions to sort by.
    private func isFirst(_ lhs: BreakdownRow, _ rhs: BreakdownRow) -> Bool {
        let (left, right) = (lhs.totals.pageViews ?? 0, rhs.totals.pageViews ?? 0)
        return left == right ? lhs.name < rhs.name : left > right
    }
}
