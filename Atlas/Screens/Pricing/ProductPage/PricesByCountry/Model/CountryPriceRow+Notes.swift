//
//  CountryPriceRow+Notes.swift
//  Atlas
//

import Foundation

extension CountryPriceRow {
    /// The popover's line about the price scheduled here, and what a new
    /// one does to it.
    var scheduledNote: String? {
        guard let scheduledText else { return nil }
        guard let queued else { return String(localized: "\(scheduledText). A new price takes its place.", comment: "kind:hint") }
        if let day = queued.startDay, let scheduled, scheduled.startDay < day {
            return String(localized: "\(scheduledText) stays until then.", comment: "kind:hint")
        }
        return queued.cancelsScheduled
            ? String(localized: "\(scheduledText) goes when you push.", comment: "kind:hint")
            : String(localized: "It takes the place of \(scheduledText).", comment: "kind:hint")
    }

    /// The other way to pay, to read: "People can also pay R$ 14,90 a month
    /// for 12 months."
    var monthlyPlanNote: String? {
        monthlyPlan.map { point in
            String(localized: "People can also pay \(currency.format(point.customerPrice)) a month for 12 months.", comment: "kind:hint")
        }
    }

    /// The steps that go with a new price: "Groups keep paying less: R$
    /// 119,90 from 2 seats and R$ 99,90 from 10."
    var groupPricesNote: String? {
        guard let steps = groupPrices?.steps, !steps.isEmpty else { return nil }
        let list = steps.map { step in
            String(localized: "\(currency.format(step.price)) from \(step.fromSeats) seats", comment: "kind:value · a group price")
        }
        return String(
            localized: "Groups keep paying less: \(list.formatted(.list(type: .and).locale(Locale(identifier: "en_GB")))).", comment: "kind:hint"
        )
    }

    /// Why a price can't be set here; today's always can.
    func stop(at price: Decimal) -> String? {
        guard PricingRow.differs(price, current.customerPrice) else { return nil }
        return CountryPriceStop.text(
            at: price, place: territory.name, currency: currency, groups: groupPrices, monthly: monthlyPlan?.customerPrice
        )
    }
}
