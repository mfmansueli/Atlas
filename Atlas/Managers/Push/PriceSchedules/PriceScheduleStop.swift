//
//  PriceScheduleStop.swift
//  Atlas
//

import Foundation

/// Why a price schedule isn't sent: App Store Connect replaces every price
/// with the schedule it gets, so Atlas stops when what's there isn't what
/// the change was made from.
enum PriceScheduleStop: LocalizedError, Hashable, Sendable {
    /// Another base country or region than when the price was set.
    case baseChanged
    /// The country's prices aren't the ones the change was made from.
    case countryChanged(territoryID: String)
    /// The base country or region would be left without a price.
    case noBasePrice(territoryID: String)
    /// A price in the schedule came without its country or price point.
    case unreadable

    var errorDescription: String? {
        switch self {
        case .baseChanged:
            String(
                localized: "The base country or region changed in App Store Connect. Refresh Pricing, then set the price again.",
                comment: "kind:error"
            )
        case let .countryChanged(territoryID):
            String(
                localized: "The price in \(AppTerritory.name(of: territoryID)) changed in App Store Connect. Refresh Pricing, then set it again.",
                comment: "kind:error"
            )
        case let .noBasePrice(territoryID):
            String(
                localized: "\(AppTerritory.name(of: territoryID)) needs a price at all times: the others follow it. Set it again in Pricing.",
                comment: "kind:error"
            )
        case .unreadable:
            String(
                localized: "Atlas couldn’t read every price set by hand, so it sent nothing. Refresh Pricing, then try again.",
                comment: "kind:error"
            )
        }
    }
}
