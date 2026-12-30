//
//  AppleAdsScore.swift
//  Atlas
//

import Foundation

/// What Atlas knows about a word's popularity in a country.
enum AppleAdsScore: Hashable, Sendable {
    case value(Int)
    /// Asked, and Apple has no score for it.
    case none
    case reading
    /// Not asked, or it didn't come.
    case unread
}
