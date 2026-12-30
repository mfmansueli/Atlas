//
//  AppleAdsPopularity.swift
//  Atlas
//

import Foundation

/// Apple's popularity of some words in one country and month: 1 to 100
/// across the country's whole App Store. Apple only has a score for the
/// words people search most, so a word that was asked for and isn't in
/// `scores` has none.
struct AppleAdsPopularity: Hashable, Sendable {
    let country: String
    /// Nil when no word had a score, so Apple named no month.
    let month: AppleAdsMonth?
    /// By `StoreSearchQuery.key(_:)`.
    let scores: [String: Int]
}
