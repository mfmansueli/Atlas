//
//  AppleAdsAccount.swift
//  Atlas
//

import Foundation

/// An Apple Ads account the key can read. Its number goes with every
/// request (`X-AP-Context`).
struct AppleAdsAccount: Hashable, Codable, Identifiable, Sendable {
    let id: Int64
    let name: String
}
