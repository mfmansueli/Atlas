//
//  AppleAdsMostSearched.swift
//  Atlas
//

import Foundation

/// The words people search most in one category and country, in one week,
/// with each word's score across the country's App Store, highest first.
/// They're every app's, not only the person's.
struct AppleAdsMostSearched: Hashable, Sendable {
    let week: AppleAdsWeek
    /// Empty when Apple has no list for the category there.
    let words: [AppleAdsIdea]
}
