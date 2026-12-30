//
//  DebugAppleAdsService.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Apple Ads for DEBUG scenes and UI tests: `KeywordsSampleData`'s scores
/// for the newest month, from an account that doesn't exist. Any IDs work,
/// except ones with `wrong` in the client ID, which are refused as Apple
/// refuses them.
struct DebugAppleAdsService: AppleAdsService {
    static let account = AppleAdsAccount(id: 123_456_789, name: "Northpier Studio")
    static let refusal = AppleAdsError.refused(details: "HTTP 400 · invalid_client")

    /// Every popularity question fails with this.
    var problem: AppleAdsError?

    func accounts(for credentials: AppleAdsCredentials) async throws(AppleAdsError) -> [AppleAdsAccount] {
        if credentials.ids.clientID.localizedCaseInsensitiveContains("wrong") { throw Self.refusal }
        return [Self.account]
    }

    func popularity(of words: [String], in country: String, for _: AppleAdsConnection) async throws(AppleAdsError) -> AppleAdsPopularity {
        if let problem { throw problem }
        var scores: [String: Int] = [:]
        for word in words {
            scores[word] = KeywordsSampleData.word(word, in: country).score
        }
        return AppleAdsPopularity(country: country, month: AppleAdsMonth.latest(at: .now), scores: scores)
    }
}
#endif
