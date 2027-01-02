//
//  DebugAppleAdsService.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Apple Ads for DEBUG scenes and UI tests: `KeywordsSampleData`'s scores
/// for the newest month and `IdeasDebugData`'s ideas, from an account that
/// doesn't exist. Any IDs work, except ones with `wrong` in the client ID,
/// which are refused as Apple refuses them.
struct DebugAppleAdsService: AppleAdsService {
    static let account = AppleAdsAccount(id: 123_456_789, name: "Northpier Studio")
    static let refusal = AppleAdsError.refused(details: "HTTP 400 · invalid_client")

    /// How the ideas come.
    enum Ideas {
        case answers
        case neverAnswers
        /// Apple has none for the app in this country.
        case none
        /// Four words and the category, then Apple asks for a minute.
        case asksForPause
    }

    /// Every popularity question fails with this.
    var problem: AppleAdsError?
    var ideas = Ideas.answers

    func accounts(for credentials: AppleAdsCredentials) async throws(AppleAdsError) -> [AppleAdsAccount] {
        if credentials.ids.clientID.localizedCaseInsensitiveContains("wrong") { throw Self.refusal }
        return [Self.account]
    }

    func popularity(of words: [String], in country: String, for _: AppleAdsConnection) async throws(AppleAdsError) -> AppleAdsPopularity {
        if let problem { throw problem }
        var scores: [String: Int] = [:]
        for word in words {
            scores[word] = IdeasDebugData.scores[word] ?? KeywordsSampleData.word(word, in: country).score
        }
        return AppleAdsPopularity(country: country, month: AppleAdsMonth.latest(at: .now), scores: scores)
    }

    func ideas(for _: String, in _: String, with _: AppleAdsConnection) async throws(AppleAdsError) -> [AppleAdsIdea] {
        if let problem { throw problem }
        switch ideas {
        case .answers: return IdeasDebugData.words
        case .neverAnswers:
            try? await Task.sleep(for: .seconds(24 * 60 * 60))
            throw .offline(details: nil)
        case .none: return []
        case .asksForPause: return Array(IdeasDebugData.words.prefix(4))
        }
    }

    func phrases(for _: String, with _: AppleAdsConnection) async throws(AppleAdsError) -> [AppleAdsIdea] {
        if let problem { throw problem }
        switch ideas {
        case .answers, .neverAnswers: return IdeasDebugData.phrases
        case .none: return []
        case .asksForPause: throw .tooMany(retryAfter: 60)
        }
    }

    func mostSearched(in genre: AppleAdsGenre, country _: String, with _: AppleAdsConnection) async throws(AppleAdsError) -> AppleAdsMostSearched {
        if let problem { throw problem }
        return AppleAdsMostSearched(week: .latest(at: .now), words: genre == .lifestyle ? IdeasDebugData.lifestyle : IdeasDebugData.otherCategory)
    }
}
#endif
