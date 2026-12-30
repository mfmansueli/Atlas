//
//  GroupPricesDraft.swift
//  Atlas
//

import Foundation

/// Lower prices for groups as the person sets them, in every country the
/// subscription has a price.
struct GroupPricesDraft: Codable, Hashable, Sendable {
    /// The country the steps are set in; the others follow from it.
    var territoryID: String
    /// Every country's steps, fewest seats first; none takes them away.
    var countries: [String: [GroupPriceStep]]
    /// The day new prices start; nil is right away.
    var startDay: String?

    var steps: [GroupPriceStep] { countries[territoryID] ?? [] }
    var isRemoval: Bool { countries.values.allSatisfy(\.isEmpty) }
}
