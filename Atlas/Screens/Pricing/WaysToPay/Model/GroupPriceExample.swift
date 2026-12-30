//
//  GroupPriceExample.swift
//  Atlas
//

import Foundation

/// What a group pays with the steps: every seat costs its own step's price.
struct GroupPriceExample: Hashable, Sendable {
    struct Part: Hashable, Sendable {
        var seats: Int
        var price: Decimal
    }

    var seats: Int
    var parts: [Part]

    var total: Decimal { parts.reduce(0) { $0 + Decimal($1.seats) * $1.price } }

    /// `seats` seats, the first at `first`.
    init(seats: Int, first: Decimal, steps: [GroupPriceStep]) {
        self.seats = seats
        var parts = [Part(seats: 1, price: first)]
        var sold = 1
        for (index, step) in steps.enumerated() where step.fromSeats <= seats {
            // Seats before the first step cost what the first one does.
            let before = step.fromSeats - 1 - sold
            if before > 0 {
                parts[parts.count - 1].seats += before
                sold += before
            }
            let last = index + 1 < steps.count ? min(steps[index + 1].fromSeats - 1, seats) : seats
            parts.append(Part(seats: last - step.fromSeats + 1, price: step.price))
            sold = last
        }
        if sold < seats { parts[parts.count - 1].seats += seats - sold }
        self.parts = parts
    }

    /// A round number of seats that reaches the last step it can without
    /// growing past what people picture: 12 for steps from 2, 10 and 50.
    static func seats(for steps: [GroupPriceStep]) -> Int {
        let starts = steps.map(\.fromSeats)
        guard let first = starts.first else { return 1 }
        let shown = starts.last { $0 <= 20 } ?? first
        return shown + 2
    }

    /// "1 at $39.99, 8 at $35.99 and 3 at $31.99".
    func partsText(_ currency: CurrencyFormat) -> String {
        parts.map { part in
            String(localized: "\(part.seats) at \(currency.format(part.price))", comment: "kind:label · seats at a price, in an example")
        }
        .formatted(.list(type: .and).locale(Locale(identifier: "en_GB")))
    }

    /// "12 seats cost $423.88 a year: 1 at $39.99, 8 at $35.99 and 3 at
    /// $31.99." `period` is "a year"; `day` the later day it's about.
    func text(_ currency: CurrencyFormat, period: String, from day: String? = nil) -> String {
        let total = currency.format(total)
        if let day {
            return String(
                localized: "From \(WaysToPayText.day(day)), \(seats) seats cost \(total) \(period): \(partsText(currency)).",
                comment: "kind:hint · an example; the period reads “a year”"
            )
        }
        return String(
            localized: "\(seats) seats cost \(total) \(period): \(partsText(currency)). Each seat pays the price of its own step.",
            comment: "kind:hint · an example; the period reads “a year”"
        )
    }
}
