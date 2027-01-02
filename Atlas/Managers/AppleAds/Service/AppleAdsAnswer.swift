//
//  AppleAdsAnswer.swift
//  Atlas
//

import Foundation

/// Reads what Apple Ads answers.
enum AppleAdsAnswer {
    struct Token: Decodable {
        var accessToken: String
        /// Seconds.
        var expiresIn: TimeInterval?
    }

    static func token(in data: Data) -> Token? {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try? decoder.decode(Token.self, from: data)
    }

    /// The accounts of `GET /v1/acls`, each once.
    static func accounts(in data: Data) -> [AppleAdsAccount]? {
        guard let body = try? JSONDecoder().decode(AccessBody.self, from: data) else { return nil }
        var seen: Set<Int64> = []
        return (body.result?.acls ?? []).compactMap { entry in
            guard let account = entry.adAccount, seen.insert(account.id).inserted else { return nil }
            return AppleAdsAccount(id: account.id, name: account.name ?? String(account.id))
        }
    }

    /// The scores of the newest month that came. Apple lists a word once
    /// per genre it's popular in, with the same score across the App Store
    /// in each.
    static func popularity(in data: Data, country: String) -> AppleAdsPopularity? {
        guard let body = try? JSONDecoder().decode(PopularityBody.self, from: data) else { return nil }
        let rows = (body.result?.rows ?? []).filter { $0.countryOrRegion?.caseInsensitiveCompare(country) ?? .orderedSame == .orderedSame }
        let month = rows.compactMap { $0.month.flatMap(AppleAdsMonth.init) }.max()
        var scores: [String: Int] = [:]
        for row in rows where row.month.flatMap(AppleAdsMonth.init) == month {
            guard let term = row.searchTerm, let score = row.searchPopularity1to100, (1...100).contains(score) else { continue }
            let key = StoreSearchQuery.key(term)
            scores[key] = max(score, scores[key] ?? 0)
        }
        return AppleAdsPopularity(country: country.uppercased(), month: month, scores: scores)
    }

    /// The words of one category's week, each once, highest score first. Two
    /// words with the same score keep Apple's order.
    static func mostSearched(in data: Data) -> [AppleAdsIdea]? {
        guard let body = try? JSONDecoder().decode(PopularityBody.self, from: data) else { return nil }
        let words = (body.result?.rows ?? []).compactMap { row -> AppleAdsIdea? in
            guard let term = row.searchTerm, let score = row.searchPopularity1to100, (1...100).contains(score) else { return nil }
            return AppleAdsIdea(text: term, popularity: score)
        }
        return inOrder(words)
    }

    /// The words Apple suggests for an app, each once, highest first.
    static func ideas(in data: Data) -> [AppleAdsIdea]? {
        guard let body = try? JSONDecoder().decode(IdeasBody.self, from: data) else { return nil }
        return inOrder((body.result ?? []).compactMap { entry in entry.text.map { AppleAdsIdea(text: $0, popularity: entry.popularity) } })
    }

    /// The phrases Apple suggests for an app, each once, highest first.
    static func phrases(in data: Data) -> [AppleAdsIdea]? {
        guard let body = try? JSONDecoder().decode(IdeasBody.self, from: data) else { return nil }
        return inOrder((body.result ?? []).compactMap { entry in entry.phrase.map { AppleAdsIdea(text: $0, popularity: entry.popularity) } })
    }

    private static func inOrder(_ ideas: [AppleAdsIdea]) -> [AppleAdsIdea] {
        var seen: Set<String> = []
        return ideas
            .filter { !StoreSearchQuery.key($0.text).isEmpty && seen.insert(StoreSearchQuery.key($0.text)).inserted }
            .enumerated()
            .sorted { lhs, rhs in
                let left = lhs.element.popularity ?? 0, right = rhs.element.popularity ?? 0
                return left == right ? lhs.offset < rhs.offset : left > right
            }
            .map(\.element)
    }

    /// Apple's code and message, for Details: the API's `error` object, or
    /// the token request's `error` word.
    static func errorDetails(in data: Data, statusCode: Int) -> String {
        let parts: [String?] = if let body = try? JSONDecoder().decode(ErrorBody.self, from: data) {
            [body.error.code, body.error.message]
        } else if let body = try? JSONDecoder().decode(TokenErrorBody.self, from: data) {
            [body.error]
        } else {
            []
        }
        return (["HTTP \(statusCode)"] + parts.compactMap(\.self)).joined(separator: " · ")
    }

    // MARK: - Bodies

    private struct AccessBody: Decodable {
        var result: AccessResult?
    }

    private struct AccessResult: Decodable {
        var acls: [AccessEntry]?
    }

    private struct AccessEntry: Decodable {
        var adAccount: AccessAccount?
    }

    private struct AccessAccount: Decodable {
        var id: Int64
        var name: String?
    }

    private struct PopularityBody: Decodable {
        var result: PopularityResult?
    }

    private struct PopularityResult: Decodable {
        var rows: [PopularityRow]?
    }

    private struct PopularityRow: Decodable {
        var month: String?
        var countryOrRegion: String?
        var searchTerm: String?
        var searchPopularity1to100: Int?
    }

    private struct IdeasBody: Decodable {
        var result: [IdeaEntry]?
    }

    /// A word has `text`, a phrase `phrase`.
    private struct IdeaEntry: Decodable {
        var text: String?
        var phrase: String?
        var popularity: Int?
    }

    private struct ErrorBody: Decodable {
        var error: ErrorContent
    }

    private struct ErrorContent: Decodable {
        var code: String?
        var message: String?
    }

    private struct TokenErrorBody: Decodable {
        var error: String
    }
}
