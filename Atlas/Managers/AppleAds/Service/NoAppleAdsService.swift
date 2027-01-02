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

    func ideas(for _: String, in _: String, with _: AppleAdsConnection) async throws(AppleAdsError) -> [AppleAdsIdea] {
        throw .offline(details: nil)
    }

    func phrases(for _: String, with _: AppleAdsConnection) async throws(AppleAdsError) -> [AppleAdsIdea] {
        throw .offline(details: nil)
    }

    func mostSearched(in _: AppleAdsGenre, country _: String, with _: AppleAdsConnection) async throws(AppleAdsError) -> AppleAdsMostSearched {
        throw .offline(details: nil)
    }
}
