//
//  OfferResultsReport.swift
//  Atlas
//

import Foundation

/// What Pricing → Results shows for trials and offers (board 101): the
/// trials card, and before and after each offer or price change.
struct OfferResultsReport: Hashable, Sendable {
    /// Nil without an offer or any trial to read.
    var trials: TrialsSummary?
    var changes: [OfferResultChange]
    /// The table, a change's metrics together, worse first.
    var rows: [OfferResultRow]

    var isEmpty: Bool { trials == nil && rows.isEmpty }

    func change(id: OfferResultChange.ID) -> OfferResultChange? {
        changes.first { $0.id == id }
    }

    func rows(of change: OfferResultChange) -> [OfferResultRow] {
        rows.filter { $0.changeID == change.id }
    }
}
