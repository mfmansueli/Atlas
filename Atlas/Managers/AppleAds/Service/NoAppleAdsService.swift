//
//  NoAppleAdsService.swift
//  Atlas
//

import Foundation

/// Asks nobody: the unit tests' host and previews.
struct NoAppleAdsService: AppleAdsService {
    func accounts(for _: AppleAdsCredentials) async throws(AppleAdsError) -> [AppleAdsAccount] {
        throw .offline(details: nil)
    }

    func popularity(of _: [String], in _: String, for _: AppleAdsConnection) async throws(AppleAdsError) -> AppleAdsPopularity {
        throw .offline(details: nil)
    }
}
