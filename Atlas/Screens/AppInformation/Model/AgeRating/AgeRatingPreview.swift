//
//  AgeRatingPreview.swift
//  Atlas
//

import Foundation

/// What the rating preview shows: the rating the answers give, the one
/// the App Store uses (higher when overridden), and the regional ratings.
struct AgeRatingPreview: Hashable, Sendable {
    /// From the answers alone.
    var calculated: AgeRating
    /// The calculated rating, or the override when it's higher.
    var effective: AgeRating
    /// Australia, Brazil, Korea and Vietnam, by their own tables.
    var regions: [AgeRatingRegion: AgeRatingRegionValue]

    /// e.g. "16+", "R 18+", "A12", "All", "00+".
    func title(in region: AgeRatingRegion) -> String {
        regions[region]?.title ?? effective.title
    }
}
