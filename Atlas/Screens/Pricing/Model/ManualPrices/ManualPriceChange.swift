//
//  ManualPriceChange.swift
//  Atlas
//

import Foundation

/// What a queued price schedule changes, country by country. It travels with
/// the request as a note for the push, which reads the schedule App Store
/// Connect has by then and changes only these countries in it: a price
/// somebody set elsewhere in the meantime stays, and a country somebody
/// changed stops the push (`PriceScheduleStop`).
struct ManualPriceChange: Codable, Hashable, Sendable {
    /// Nil: there was no price at all.
    var baseBefore: String?
    var baseTerritoryID: String
    var edits: [ManualPriceEdit]
    /// The day chosen for the new prices; nil: as soon as Apple allows.
    var startDay: String?

    init(from before: ManualPriceSchedule?, to after: ManualPriceSchedule, startDay: String? = nil) {
        baseBefore = before?.baseTerritoryID
        baseTerritoryID = after.baseTerritoryID
        self.startDay = startDay
        let territoryIDs = Set((before?.prices ?? []).map(\.territoryID)).union(after.prices.map(\.territoryID))
        edits = territoryIDs.sorted().compactMap { territoryID in
            let old = before?.prices(in: territoryID) ?? []
            let new = after.prices(in: territoryID)
            return old == new ? nil : ManualPriceEdit(territoryID: territoryID, before: old, after: new)
        }
    }

    /// Everything stays as it is.
    var isEmpty: Bool { edits.isEmpty && baseBefore == baseTerritoryID }

    /// Puts back what was there; nil when there was no price, which App
    /// Store Connect can't go back to.
    var reversed: ManualPriceChange? {
        guard let baseBefore else { return nil }
        var change = self
        change.baseBefore = baseTerritoryID
        change.baseTerritoryID = baseBefore
        change.edits = edits.map(\.reversed)
        change.startDay = nil
        return change
    }

    /// The schedule to send: what App Store Connect has now with these
    /// countries changed. A day that has passed since starts now.
    func applied(to now: ManualPriceSchedule?, today: String) throws(PriceScheduleStop) -> ManualPriceSchedule {
        guard now?.baseTerritoryID == baseBefore || now?.baseTerritoryID == baseTerritoryID else { throw .baseChanged }
        var schedule = now ?? ManualPriceSchedule(baseTerritoryID: baseTerritoryID, prices: [], today: today)
        schedule.baseTerritoryID = baseTerritoryID
        for edit in edits {
            let there = now?.prices(in: edit.territoryID) ?? []
            let after = ManualPriceSchedule.timeline(edit.after, today: today)
            guard there == ManualPriceSchedule.timeline(edit.before, today: today) || there == after else {
                throw .countryChanged(territoryID: edit.territoryID)
            }
            schedule.replace(after, in: edit.territoryID)
        }
        guard schedule.hasContinuousBase else { throw .noBasePrice(territoryID: baseTerritoryID) }
        return schedule
    }
}
