//
//  PricesByCountrySummary.swift
//  Atlas
//

import Foundation

/// The line under a product's row in Review & Push: "Brazil R$ 199,90,
/// Japan back to automatic. Applies when you push." The first few countries
/// by name, then how many more. An in-app purchase's prices for a later
/// day say which: "… Starts on Feb 1, 2027."
enum PricesByCountrySummary {
    struct Item: Hashable, Sendable {
        var name: String
        var isAutomatic: Bool
        /// The new price, as the territory writes it.
        var price: String
        /// Its scheduled price goes, so today's stays.
        var staysToday = false
    }

    /// How many countries the line names before "and N more".
    static let listedCount = 3

    static func text(_ items: [Item], startDay: String? = nil) -> String {
        let sorted = items.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        var parts = sorted.prefix(listedCount).map(part)
        let more = sorted.count - listedCount
        if more > 0 {
            parts.append(String(localized: "and \(more) more", comment: "kind:label"))
        }
        let list = parts.joined(separator: ", ")
        guard let day = PriceSchedule(startDay: startDay).startDate, items.contains(where: { !$0.staysToday }) else {
            return String(localized: "\(list). Applies when you push.", comment: "kind:label")
        }
        return String(localized: "\(list). Starts on \(PricingText.date(day)).", comment: "kind:label")
    }

    private static func part(_ item: Item) -> String {
        if item.staysToday { return String(localized: "\(item.name) keeps today’s price", comment: "kind:label") }
        return item.isAutomatic
            ? String(localized: "\(item.name) back to automatic", comment: "kind:label")
            : "\(item.name) \(item.price)"
    }
}
