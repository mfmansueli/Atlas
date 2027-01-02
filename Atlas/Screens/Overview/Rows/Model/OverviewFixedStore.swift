//
//  OverviewFixedStore.swift
//  Atlas
//

import Foundation
import Observation

/// What was fixed from the Overview since Atlas opened: the row stays as a
/// green checkmark until the check that found it has run again.
@MainActor
@Observable
final class OverviewFixedStore: AppKeyedStore {
    static let shared = OverviewFixedStore()

    struct Fixed: Hashable, Sendable {
        var row: OverviewRowContent
        var date: Date
    }

    private(set) var fixed: [StoreApp.ID: [Fixed]] = [:]

    func add(_ row: OverviewRowContent, for appID: StoreApp.ID, at date: Date = .now) {
        fixed[appID, default: []].removeAll { $0.row.id == row.id }
        fixed[appID, default: []].append(Fixed(row: row, date: date))
    }

    /// An Undo put the old text back.
    func remove(_ rowID: OverviewRowContent.ID, for appID: StoreApp.ID) {
        fixed[appID]?.removeAll { $0.row.id == rowID }
    }

    /// The rows still to show for a report: a later check that finds the
    /// same thing again is right, and the checkmark goes.
    func rows(for appID: StoreApp.ID, report: ReviewRiskReport?) -> [OverviewRowContent] {
        (fixed[appID] ?? []).filter { fixed in
            guard let report, report.updatedAt ?? report.checkedAt > fixed.date else { return true }
            return !report.risks.contains { fixed.row.id == "risk.\($0.id)" }
        }.map(\.row)
    }

    // MARK: - Start Over in the Sample App

    func takeOut(_ appID: StoreApp.ID) -> @MainActor () -> Void {
        let kept = fixed[appID]
        fixed[appID] = nil
        return { self.fixed[appID] = kept }
    }
}
