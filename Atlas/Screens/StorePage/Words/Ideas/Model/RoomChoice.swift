//
//  RoomChoice.swift
//  Atlas
//

import Foundation

/// One of the person's words, as what Make Room… could take out.
struct RoomChoice: Identifiable, Hashable, Sendable {
    /// The most it offers.
    static let shown = 4

    let word: String
    let score: AppleAdsScore
    /// The characters it frees, its comma included.
    let frees: Int
    /// The field's count after the swap.
    let count: Int

    var id: String { StoreSearchQuery.key(word) }

    var fits: Bool { count <= KeywordAnalysis.limit.maximum }

    /// The words with the lowest score that free enough; the ones without a
    /// score come after, since Apple not scoring a word doesn't mean nobody
    /// searches it. When none frees enough, the ones that free the most.
    static func choices(adding words: [String], to keywords: String, score: (String) -> AppleAdsScore) -> [RoomChoice] {
        let now = KeywordAnalysis.limit.count(keywords)
        let all = WordSwap.words(in: keywords).map { word in
            let kept = WordFit.removing(word, from: keywords)
            return RoomChoice(
                word: word, score: score(word), frees: now - KeywordAnalysis.limit.count(kept), count: IdeaRoom(adding: words, to: kept).count
            )
        }
        let fitting = all.filter(\.fits)
        guard !fitting.isEmpty else { return Array(all.sorted { $0.frees > $1.frees }.prefix(shown)) }
        let scored = fitting.filter { $0.score.points > 0 }.sorted { $0.score.points < $1.score.points }
        return Array((scored + fitting.filter { $0.score.points == 0 }).prefix(shown))
    }

    /// "Popularity 18 · frees 11 characters".
    var detail: String {
        let frees = String(localized: "frees \(frees) characters", comment: "kind:detail · Make Room, what taking the word out leaves")
        return switch score {
        case let .value(score):
            [String(localized: "Popularity \(score)", comment: "kind:detail · Make Room, one of the person's words"), frees].joined(separator: " · ")
        case .none:
            [String(localized: "No popularity score", comment: "kind:title · Check Words, a word without a score"), frees].joined(separator: " · ")
        case .reading, .unread: String(localized: "Frees \(self.frees) characters", comment: "kind:detail · Make Room, what taking the word out leaves")
        }
    }

    /// "reflection, popularity 18, frees 11 characters, 1 of 4. Fits, 93 of
    /// 100", for VoiceOver; the chosen one says the count after the swap.
    func speech(position: Int, of total: Int, isChosen: Bool) -> String {
        let facts = [
            word, score.ideaSpeech, String(localized: "frees \(frees) characters", comment: "kind:detail · Make Room, what taking the word out leaves"),
            String(localized: "\(position) of \(total)", comment: "kind:progress-step"),
        ].compactMap(\.self).joined(separator: ", ")
        guard isChosen else { return facts }
        let limit = KeywordAnalysis.limit.maximum
        let fit = fits
            ? String(localized: "Fits, \(count) of \(limit)", comment: "kind:accessibility-label · Make Room, the count after the swap")
            : String(localized: "Doesn’t fit, \(count) of \(limit)", comment: "kind:accessibility-label · Make Room, the count after the swap")
        return "\(facts). \(fit)"
    }

    /// The footer: "Fits: 93 of 100".
    var fitText: String {
        let limit = KeywordAnalysis.limit.maximum
        return fits
            ? String(localized: "Fits: \(count) of \(limit)", comment: "kind:status · Make Room, the count after the swap")
            : String(localized: "Doesn’t fit: \(count) of \(limit)", comment: "kind:error · Make Room, the count after the swap")
    }
}
