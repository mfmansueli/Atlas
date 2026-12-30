//
//  PendingChange+ScheduledPrice.swift
//  Atlas
//

import Foundation

// What a queued price change does with a price App Store Connect has for a
// later day: takes its place, or only takes it away.
extension PendingChange {
    /// Prices by Country's Cancel on a scheduled price: today's price stays,
    /// so it sets none.
    var cancelsScheduledPrice: Bool {
        requests.count == 1 && requests[0].method == .delete && ScheduledPriceRemoval(requests[0]) != nil
    }

    /// Whether its requests for the territory delete that scheduled price;
    /// true too when they set and delete nothing there.
    func takesAway(_ priceID: String, territoryID: String) -> Bool {
        for request in requests {
            if let price = SubscriptionPriceCreateRequest(request), price.territoryID == territoryID {
                return price.atlas?.replaces?.id == priceID
            }
            if let removal = ScheduledPriceRemoval(request), removal.price.territoryID == territoryID {
                return removal.price.id == priceID
            }
        }
        return true
    }
}
