//
//  WordsViewModel+Trying.swift
//  Atlas
//

import Foundation

// Try a Word: the same questions as the table's, for a word that isn't
// among the keywords yet.
extension WordsViewModel {
    /// How long the person has to stop typing for: a word in the middle of
    /// being typed would use up one of the minute's requests.
    static let typingPause: Duration = .milliseconds(700)

    /// Asks for the word in the sheet; typing starts it over.
    func tryWord(after pause: Duration = typingPause) async {
        let word = trying.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !word.isEmpty, !word.contains(",") else { return }
        let query = query(for: word)
        if reading(of: word).facts == nil {
            guard await (try? Task.sleep(for: pause)) != nil else { return }
        }
        async let popularity: Void = readPopularity(of: word)
        while reading(of: word).facts == nil, !Task.isCancelled {
            set(.reading, for: query)
            switch await page.services.storeSearch.outcome(for: query) {
            case let .found(answer): set(.read(WordFacts(word: query.word, answer: answer)), for: query)
            case .waits:
                set(.waiting, for: query)
                guard await page.services.storeSearch.wait() else { break }
                continue
            case .failed: if !Task.isCancelled { set(.failed, for: query) }
            }
            break
        }
        await popularity
    }

    /// A word that doesn't get its score shows a dash; why is said beside
    /// the table, where the connection is.
    private func readPopularity(of word: String) async {
        guard let ads, ads.isConnected else { return }
        do throws(AppleAdsError) {
            try await ads.read([word], in: country)
        } catch {
            if !Task.isCancelled { setPopularityError(error) }
        }
    }

    /// Which month the sheet's score is for: Apple's changes every month.
    var tryingMonthText: String? {
        guard hasPopularity, let month = ads?.month(in: country)?.title() else { return nil }
        return String(localized: "Popularity is Apple’s score for \(month), 1 to 100.", comment: "kind:description · Try a Word; the month, e.g. November")
    }

    /// Under the sheet's numbers: the apps, or why there are none yet.
    func tryingText(_ reading: WordReading) -> String? {
        switch reading {
        case .reading: nil
        case .waiting: String(localized: "Its turn comes in about a minute, on its own.", comment: "kind:status · Check Words, the chosen word waits")
        case .failed: String(localized: "Apple’s search didn’t answer. You can still add the word.", comment: "kind:error · Try a Word")
        case let .read(facts) where facts.apps.isEmpty:
            String(localized: "It shows no apps for this word.", comment: "kind:empty-state · Check Words, Apple shows no app for the word")
        case let .read(facts):
            String(
                localized: "Some apps Apple shows for it: \(facts.apps.prefix(WordAppsCard.shownApps).map(\.name).formatted(.list(type: .and))).",
                comment: "kind:description · Try a Word; the apps' names"
            )
        }
    }
}
