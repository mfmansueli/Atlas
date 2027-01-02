//
//  IdeasReadKey.swift
//  Atlas
//

import Foundation

/// What Ideas from Apple needs answers for; a new one asks again, for what
/// isn't here yet.
struct IdeasReadKey: Hashable, Sendable {
    let isShown: Bool
    let country: String
    let genre: AppleAdsGenre?
    let attempts: Int
    /// The Apple Ads account, so connecting one asks right away.
    let account: Int64?
}
