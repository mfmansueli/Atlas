//
//  EqualizedGroupPrice.swift
//  Atlas
//

import Foundation

/// Apple's prices for a set of steps in one country, worked out from
/// another (`subscriptionPriceTierEqualizations`): price points alone.
struct EqualizedGroupPrice: Hashable, Sendable {
    /// The first seat's point Apple counted with. Where the country's price
    /// was set apart it's another one, and the steps don't fit it.
    var firstPointID: String
    /// Each step's point, by the seats it starts at.
    var points: [Int: String]
}
