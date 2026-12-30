//
//  WaysToPayNextRow.swift
//  Atlas
//

import Foundation

/// One line of the table that compares today's price with the one on its
/// way: "2 to 9 · $35.99 · $34.99 · −$1.00".
struct WaysToPayNextRow: Identifiable, Hashable, Sendable {
    var id: String
    var title: String
    var today: Decimal?
    var next: Decimal?

    var isSame: Bool { today == next }

    /// "−$1.00", "+€0.50", "Same", or "New" and "Goes" where a step starts
    /// or ends.
    func changeText(_ currency: CurrencyFormat) -> String {
        guard let today else { return String(localized: "New", comment: "kind:value · a step that starts") }
        guard let next else { return String(localized: "Removed", comment: "kind:label") }
        guard today != next else { return String(localized: "Same", comment: "kind:value · the price doesn’t change") }
        return (next < today ? "−" : "+") + currency.format((next - today).magnitude)
    }

    /// The first seat, then every step of either set.
    static func groups(today: [GroupPriceStep], next: [GroupPriceStep], first: Decimal, nextFirst: Decimal) -> [WaysToPayNextRow] {
        let starts = Set((today + next).map(\.fromSeats)).sorted()
        let firstRow = WaysToPayNextRow(id: "1", title: WaysToPayText.theFirst, today: first, next: nextFirst)
        return [firstRow] + starts.enumerated().map { index, from in
            func price(_ steps: [GroupPriceStep], _ first: Decimal) -> Decimal {
                steps.last { $0.fromSeats <= from }?.price ?? first
            }
            return WaysToPayNextRow(
                id: "\(from)", title: WaysToPayText.range(from: from, next: index + 1 < starts.count ? starts[index + 1] : nil),
                today: price(today, first), next: price(next, nextFirst)
            )
        }
    }

    /// Countries whose monthly price changes, in the order Ways to Pay shows
    /// them.
    static func monthly(today: [String: Decimal], next: [String: Decimal]) -> [WaysToPayNextRow] {
        WaysToPayText.ordered(Set(next.keys)).map { id in
            WaysToPayNextRow(id: id, title: WaysToPayText.place(id), today: today[id], next: next[id])
        }
    }
}
