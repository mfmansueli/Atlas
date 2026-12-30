//
//  WaysToPayDebugLaunch.swift
//  Atlas
//

#if DEBUG
import Foundation

/// What a Ways to Pay scene does once its tab is read, through the calls a
/// person's clicks make.
struct WaysToPayDebugLaunch {
    /// One step after another.
    enum Action: Hashable {
        /// Set Up… or Edit….
        case edit(WayToPay)
        /// Sets each step's price, and the day the prices start.
        case groupPrices([Decimal], startDay: String?)
        /// Types a price that breaks Apple's rule.
        case monthlyPrice(Decimal)
        /// Add to Review & Push, which keeps the toast.
        case add(WayToPay)
        case chooseCountries
        /// Only in these countries.
        case countries(Set<String>)
        case confirm(WaysToPayConfirmation)
        /// The confirmation's red button.
        case confirmed(WaysToPayConfirmation)
        /// The assistant's idea arrived.
        case suggest(WayToPay)
    }

    var state = WaysToPayDebugState.off
    var actions: [Action] = []
}
#endif
