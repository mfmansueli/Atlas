//
//  StoreSearchAnswer.swift
//  Atlas
//

import Foundation

/// The apps Apple's public search showed for a word, and when. They're
/// sorted by number of ratings as they arrive: the order Apple gave them in
/// says nothing Atlas can stand behind, so it isn't kept anywhere.
struct StoreSearchAnswer: Hashable, Codable, Sendable {
    let apps: [StoreSearchApp]
    let date: Date

    init(apps: [StoreSearchApp], date: Date) {
        self.apps = apps.sorted { lhs, rhs in
            lhs.ratingCount == rhs.ratingCount
                ? lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
                : lhs.ratingCount > rhs.ratingCount
        }
        self.date = date
    }

    /// Reads the search's JSON; throws when it isn't one.
    init(data: Data, date: Date) throws {
        let body = try JSONDecoder().decode(Body.self, from: data)
        var seen: Set<Int> = []
        let apps = body.results.compactMap { result -> StoreSearchApp? in
            guard let id = result.trackId, let name = result.trackName, seen.insert(id).inserted else { return nil }
            return StoreSearchApp(id: id, name: name, ratingCount: result.userRatingCount ?? 0)
        }
        self.init(apps: Array(apps.prefix(StoreSearchQuery.appCount)), date: date)
    }

    private struct Body: Decodable {
        var results: [Result]
    }

    private struct Result: Decodable {
        var trackId: Int?
        var trackName: String?
        var userRatingCount: Int?
    }
}
