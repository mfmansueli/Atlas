//
//  WaysToPayStop.swift
//  Atlas
//

import Foundation

/// Why a change to how people pay stops before anything is sent: App Store
/// Connect isn't as it was when the change was made.
enum WaysToPayStop: LocalizedError, Hashable, Sendable {
    /// Another price is in effect or scheduled in these countries.
    case pricesChanged(territoryIDs: [String])
    /// Monthly payments are offered in other countries than they were.
    case countriesChanged

    var errorDescription: String? {
        switch self {
        case let .pricesChanged(territoryIDs):
            let first = territoryIDs.first.map(WaysToPayText.sentencePlace) ?? ""
            return territoryIDs.count > 1
                ? String(
                    localized: "Prices changed in \(first) and \(territoryIDs.count - 1) more since Pricing read them. Refresh Pricing, then set this again.",
                    comment: "kind:error"
                )
                : String(
                    localized: "The price in \(first) changed since Pricing read it. Refresh Pricing, then set this again.",
                    comment: "kind:error"
                )
        case .countriesChanged:
            return String(
                localized: "Where people can pay monthly changed since Pricing read it. Refresh Pricing, then set this again.",
                comment: "kind:error"
            )
        }
    }
}
