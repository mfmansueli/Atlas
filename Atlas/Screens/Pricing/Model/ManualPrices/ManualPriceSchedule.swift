//
//  ManualPriceSchedule.swift
//  Atlas
//

import Foundation

/// The hand-set prices of the app's or an in-app purchase's price schedule,
/// as they are from one day on. Every country without one follows Apple's
/// automatic price.
///
/// App Store Connect replaces the whole schedule with the one it's sent, so
/// Atlas changes one country here and sends all of them: what the others
/// have, now and later, stays. In each country the prices follow one
/// another, the last one without an end, or Apple's automatic price takes
/// over from the day it ends.
struct ManualPriceSchedule: Hashable, Sendable {
    var baseTerritoryID: String
    private(set) var prices: [ManualPrice]

    /// The schedule as it is on `today`: prices that ended are left out, and
    /// the one in effect has no start day.
    init(baseTerritoryID: String, prices: [ManualPrice], today: String) {
        self.baseTerritoryID = baseTerritoryID
        self.prices = Self.timeline(prices, today: today)
    }

    // MARK: - Reading

    /// One country's prices, in the order they apply.
    func prices(in territoryID: String) -> [ManualPrice] {
        prices.filter { $0.territoryID == territoryID }
    }

    /// The price set by hand there today.
    func current(in territoryID: String) -> ManualPrice? {
        prices(in: territoryID).first { $0.startDay == nil }
    }

    /// What's set by hand there for a later day.
    func later(in territoryID: String) -> [ManualPrice] {
        prices(in: territoryID).filter { $0.startDay != nil }
    }

    /// Countries with a price set by hand today.
    var currentTerritoryIDs: Set<String> {
        Set(prices.filter { $0.startDay == nil }.map(\.territoryID))
    }

    /// Apple works every automatic price out from the base one, so it needs
    /// a price from now on, without a gap or an end.
    var hasContinuousBase: Bool {
        let base = prices(in: baseTerritoryID)
        guard base.first?.startDay == nil, let last = base.last, last.endDay == nil else { return false }
        return zip(base, base.dropFirst()).allSatisfy { $0.endDay == $1.startDay }
    }

    // MARK: - Changing one country

    /// A new price there, from `day` on (nil: now). What applies before that
    /// day stays until then; what was set for that day or later goes.
    mutating func set(_ pricePointID: String, in territoryID: String, from day: String? = nil) {
        var kept = before(day, in: territoryID)
        if let last = kept.last, last.pricePointID == pricePointID, last.endDay == day {
            kept[kept.count - 1].endDay = nil
        } else {
            kept.append(ManualPrice(territoryID: territoryID, pricePointID: pricePointID, startDay: day))
        }
        replace(kept, in: territoryID)
    }

    /// Apple's automatic price there, from `day` on (nil: now).
    mutating func useAutomatic(in territoryID: String, from day: String? = nil) {
        replace(before(day, in: territoryID), in: territoryID)
    }

    /// Takes back what's set there for later: today's price stays. One that
    /// ends by itself keeps its end.
    mutating func keepToday(in territoryID: String) {
        guard var current = current(in: territoryID) else { return replace([], in: territoryID) }
        if current.endDay == later(in: territoryID).first?.startDay { current.endDay = nil }
        replace([current], in: territoryID)
    }

    /// Puts `new` in place of everything the country has.
    mutating func replace(_ new: [ManualPrice], in territoryID: String) {
        prices = Self.sorted(prices.filter { $0.territoryID != territoryID } + new)
    }

    // MARK: - Private

    /// What applies there before `day`, ending on it.
    private func before(_ day: String?, in territoryID: String) -> [ManualPrice] {
        guard let day else { return [] }
        return prices(in: territoryID).filter { ($0.startDay ?? "") < day }.map { price in
            var price = price
            // Days compare as text: "2027-02-01".
            price.endDay = min(price.endDay ?? day, day)
            return price
        }
    }

    /// Each country's prices from `today` on: the latest one that started,
    /// then the ones to come, each ending no later than the next starts.
    static func timeline(_ prices: [ManualPrice], today: String) -> [ManualPrice] {
        let open = prices.filter { price in price.endDay.map { $0 > today } ?? true }
        return sorted(Dictionary(grouping: open, by: \.territoryID).values.flatMap { prices in
            let inOrder = prices.sorted { ($0.startDay ?? "") < ($1.startDay ?? "") }
            var line = inOrder.filter { ($0.startDay ?? "") > today }
            if var current = inOrder.last(where: { ($0.startDay ?? "") <= today }) {
                current.startDay = nil
                line.insert(current, at: 0)
            }
            for index in line.indices.dropLast() {
                guard let next = line[index + 1].startDay else { continue }
                line[index].endDay = min(line[index].endDay ?? next, next)
            }
            return line
        })
    }

    private static func sorted(_ prices: [ManualPrice]) -> [ManualPrice] {
        prices.sorted { ($0.territoryID, $0.startDay ?? "") < ($1.territoryID, $1.startDay ?? "") }
    }
}
