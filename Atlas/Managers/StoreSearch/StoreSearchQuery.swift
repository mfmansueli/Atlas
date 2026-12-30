//
//  StoreSearchQuery.swift
//  Atlas
//

import Foundation

/// One word in one country's App Store: what the public search is asked,
/// and what a day's answer is kept under.
struct StoreSearchQuery: Hashable, Codable, Sendable {
    /// Trimmed and in lower case, so “Mood” and “mood” are one question.
    let word: String
    /// ISO 3166 alpha-2, upper case.
    let country: String
    let kind: StoreSearchKind

    /// The apps each question asks for. Apple may answer with fewer, so
    /// what's shown counts the ones that came.
    static let appCount = 10

    init(_ word: String, country: String, kind: StoreSearchKind = .iPhone) {
        self.word = Self.key(word)
        self.country = country.uppercased()
        self.kind = kind
    }

    /// What tells one word from another.
    static func key(_ word: String) -> String {
        word.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    /// `https://itunes.apple.com/search?term=mood&country=us&entity=software&limit=10`.
    /// https://developer.apple.com/library/archive/documentation/AudioVideo/Conceptual/iTuneSearchAPI/Searching.html
    var url: URL? {
        var components = URLComponents(string: "https://itunes.apple.com/search")
        components?.queryItems = [
            URLQueryItem(name: "term", value: word),
            URLQueryItem(name: "country", value: country.lowercased()),
            URLQueryItem(name: "entity", value: kind.rawValue),
            URLQueryItem(name: "limit", value: String(Self.appCount)),
        ]
        // A plus in a word would be read as a space.
        let query = components?.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        components?.percentEncodedQuery = query
        return components?.url
    }
}
