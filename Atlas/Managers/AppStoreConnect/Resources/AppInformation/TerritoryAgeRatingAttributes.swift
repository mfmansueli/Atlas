//
//  TerritoryAgeRatingAttributes.swift
//  Atlas
//

import Foundation

/// The attribute of a `territoryAgeRatings` resource: the app's age rating
/// in one country (`AppStoreAgeRating`, kept as text so a value this build
/// doesn't know never fails the read).
struct TerritoryAgeRatingAttributes: Decodable, Sendable {
    var appStoreAgeRating: String?
}
