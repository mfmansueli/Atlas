//
//  AppleAdsConnection.swift
//  Atlas
//

import Foundation

/// The key that worked and the account it reads popularity from.
struct AppleAdsConnection: Hashable, Sendable {
    let credentials: AppleAdsCredentials
    let account: AppleAdsAccount
}
