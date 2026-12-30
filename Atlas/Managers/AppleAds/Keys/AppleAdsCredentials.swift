//
//  AppleAdsCredentials.swift
//  Atlas
//

import Foundation

/// What a request to Apple Ads is signed with.
struct AppleAdsCredentials: Hashable, Sendable {
    let ids: AppleAdsIDs
    let key: AppleAdsKey
}
