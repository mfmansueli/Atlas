//
//  KeywordsDebugData.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Board 111's words: what Apple's public search would show for Lumen's
/// keywords in the United States and the United Kingdom, as the JSON it
/// sends, and Apple Ads' scores. Every app is made up, and nothing here
/// asks Apple.
enum KeywordsDebugData {
    /// What the design counts for a word: its score (nil: none), the apps
    /// with 1,000 ratings or more, and the ones with it in their name.
    struct Word {
        var score: Int?
        var withManyRatings: Int
        var withWordInName: Int

        init(_ score: Int?, _ withManyRatings: Int, _ withWordInName: Int) {
            self.score = score
            self.withManyRatings = withManyRatings
            self.withWordInName = withWordInName
        }
    }

    static let unitedStates: [String: Word] = [
        "journal": Word(62, 9, 8), "planner": Word(60, 9, 8), "diary": Word(58, 8, 7), "habit": Word(55, 9, 6),
        "mood": Word(47, 8, 5), "writing": Word(44, 8, 2), "gratitude": Word(31, 6, 4), "memories": Word(29, 6, 2),
        "mindful": Word(22, 7, 3), "self care": Word(nil, 7, 3), "reflection": Word(18, 4, 1), "prompts": Word(36, 5, 1),
    ]

    static let unitedKingdom: [String: Word] = [
        "journal": Word(58, 9, 7), "planner": Word(63, 9, 8), "diary": Word(66, 9, 8), "habit": Word(49, 8, 6),
        "mood": Word(41, 7, 4), "writing": Word(40, 8, 2), "gratitude": Word(27, 6, 3), "memories": Word(30, 6, 2),
        "mindful": Word(19, 7, 3), "self care": Word(nil, 7, 3), "reflection": Word(15, 4, 1), "prompts": Word(33, 5, 1),
    ]

    /// Lumen's keywords with the suggested word in place of “memories”.
    static let swappedKeywords = "diary,mood,gratitude,reflection,writing,mindful,habit,prompts,self care,planner,journal"
    static let addedKeywords = "diary,mood,gratitude,reflection,writing,mindful,habit,memories,self care,planner,journal,prompts"
    /// Lumen's subtitle here: the sample's already says “prompts”, which
    /// then wouldn't be worth a keyword.
    static let subtitle = "A quiet page every night"

    static func word(_ word: String, in country: String) -> Word {
        let table = country.uppercased() == "GB" ? unitedKingdom : unitedStates
        if let known = table[word] { return known }
        // Any other word: made up, and the same every time.
        let seed = word.unicodeScalars.reduce(country.count) { $0 + Int($1.value) }
        return Word(seed.isMultiple(of: 5) ? nil : 10 + seed % 50, 4 + seed % 6, seed % 4)
    }

    // MARK: - The public search's answer

    /// The body of `https://itunes.apple.com/search` for `url`'s word and
    /// country, in the alphabet's order: Atlas sorts it.
    static func searchBody(for url: URL) throws -> Data {
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let term = items.first { $0.name == "term" }?.value ?? "", country = items.first { $0.name == "country" }?.value ?? "us"
        let apps = apps(for: term, in: country).sorted { $0.trackName < $1.trackName }
        return try JSONEncoder().encode(Answer(resultCount: apps.count, results: apps))
    }

    private struct Answer: Encodable {
        var resultCount: Int
        var results: [App]
    }

    private struct App: Encodable {
        var trackId: Int
        var trackName: String
        var userRatingCount: Int
    }

    private static let names = [
        "Daybook", "Quiet Pages", "Feelwell", "Page a Day", "Stillpoint", "Morrow", "Evenly", "Northlight", "Inkling", "Softly",
    ]
    private static let ratings = [212_000, 98000, 41000, 36000, 18400, 9700, 5200, 3100, 1800]
    private static let fewRatings = [840, 510, 260, 140, 90, 41, 12]

    /// Ten apps with the word's counts: the design's own for “mood” and
    /// “prompts”, others with the word added to some names.
    private static func apps(for term: String, in country: String) -> [App] {
        let counts = word(term, in: country)
        let title = term.capitalized
        var apps = featured(term, in: country)
        let taken = Set(apps.map { $0.trackName.split(separator: ":").first.map(String.init) ?? $0.trackName })
        var named = counts.withWordInName - apps.count { KeywordNameMatch.isKeyword(term, inName: $0.trackName) }
        for name in names where apps.count < StoreSearchQuery.appCount && !taken.contains(name) {
            let index = apps.count
            // The featured apps keep the most ratings.
            let most = apps.last.map { $0.userRatingCount * 9 / 10 } ?? .max
            let count = index < counts.withManyRatings ? min(ratings[min(index, ratings.count - 1)], most) : fewRatings[index - counts.withManyRatings]
            apps.append(App(trackId: 1_000_000 + index, trackName: named > 0 ? "\(name): \(title)" : name, userRatingCount: count))
            named -= 1
        }
        return apps
    }

    private static func featured(_ term: String, in country: String) -> [App] {
        let isUK = country.lowercased() == "gb"
        let apps: [(String, Int)] = switch term {
        case "mood" where isUK:
            [("Daybook: Mood Journal", 31000), ("Quiet Pages", 12000), ("Moodline", 9400), ("Feelwell", 6100)]
        case "mood":
            [("Daybook: Mood Journal", 212_000), ("Moodline", 98000), ("Quiet Pages", 41000), ("Feelwell", 36000)]
        case "prompts":
            [("Daybook", 212_000), ("Quiet Pages", 41000), ("Prompts Daily", 19000), ("Page a Day", 11000)]
        default: []
        }
        return apps.enumerated().map { App(trackId: 900_000 + $0.offset, trackName: $0.element.0, userRatingCount: $0.element.1) }
    }

    // MARK: - Asking

    /// How the search answers in a scene.
    enum Search {
        case answers
        /// Apple refuses after eight words; the wait never ends.
        case asksForPause
        /// This minute's requests are nearly used up.
        case isFull
        case fails
        case neverAnswers
    }

    static func lookup(_ search: Search = .answers) -> StoreSearchLookup {
        var lookup = StoreSearchLookup(fetch: { try searchBody(for: $0) }, cache: StoreSearchCache(directory: nil), pace: StoreRatingPace())
        switch search {
        case .answers: break
        case .asksForPause:
            let late = Set(WordSwap.words(in: StorePageSampleData.remoteTexts[.englishUS]?[.keywords] ?? "").dropFirst(8))
            lookup.fetch = { url in
                let term = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "term" }?.value ?? ""
                if late.contains(term) { throw StoreRatingRefusal(statusCode: 403) }
                return try searchBody(for: url)
            }
            lookup.wait = { await (try? Task.sleep(for: .seconds(24 * 60 * 60))) != nil }
        case .isFull:
            let pace = StoreRatingPace()
            lookup.pace = pace
            lookup.fetch = { url in
                // Each answer takes three turns, as if ratings were read too.
                _ = await pace.take(at: .now)
                _ = await pace.take(at: .now)
                return try searchBody(for: url)
            }
            lookup.wait = { await (try? Task.sleep(for: .seconds(24 * 60 * 60))) != nil }
        case .fails: lookup.fetch = { _ in throw URLError(.notConnectedToInternet) }
        case .neverAnswers:
            lookup.fetch = { url in
                try await Task.sleep(for: .seconds(24 * 60 * 60))
                return try searchBody(for: url)
            }
        }
        return lookup
    }
}
#endif
