//
//  ReviewAPIResource.swift
//  Atlas
//

import Foundation

/// Any resource a review submission is made of, with the few fields the
/// Submit sheet reads from each: a submission's item, a purchase and its
/// versions, texts and pictures, a retention message, a library file.
struct ReviewAPIResource: Decodable, Sendable {
    var type: String
    var id: String
    var attributes: ReviewAPIAttributes?
    var relationships: [String: PricingAPIRelationship]?

    var identifier: PricingAPIIdentifier { PricingAPIIdentifier(type: type, id: id) }

    func related(_ name: String) -> [PricingAPIIdentifier] {
        relationships?[name]?.data?.identifiers ?? []
    }
}
