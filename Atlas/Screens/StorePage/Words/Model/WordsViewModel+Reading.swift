//
//  WordsViewModel+Reading.swift
//  Atlas
//

import Foundation

// Asking for the words: a few at a time from the public search, going on by
// itself after a pause, and all together from Apple Ads.
extension WordsViewModel {
    private var search: StoreSearchLookup { page.services.storeSearch }

    /// Reads every word that isn't read yet, until none is left or the page
    /// closes. A suggestion's word and the one on screen come first.
    func readWords() async {
        while !Task.isCancelled {
            let left = queriesToRead
            guard !left.isEmpty else { break }
            for query in left where readings[query] != .waiting {
                set(.reading, for: query)
            }
            guard let isRefusal = await ask(left) else { break }
            guard !Task.isCancelled else { return }
            setWait(isRefusal: isRefusal)
            guard await search.wait() else { return }
        }
        if !Task.isCancelled { setWait(isRefusal: nil) }
    }

    private var queriesToRead: [StoreSearchQuery] {
        let first = (swap?.added ?? []) + (shownWord.map { [$0] } ?? [])
        var seen: Set<StoreSearchQuery> = []
        return (first + words).map(query).filter { query in
            guard seen.insert(query).inserted else { return false }
            return readings[query]?.facts == nil
        }
    }

    /// Asks a few at a time. Returns whether Apple refused when some have
    /// to wait, or nil when every one was answered or failed.
    private func ask(_ queries: [StoreSearchQuery]) async -> Bool? {
        var isRefusal: Bool?
        await search.ask(queries) { query, outcome in
            switch outcome {
            case let .found(answer): set(.read(WordFacts(word: query.word, answer: answer)), for: query)
            case .failed: set(.failed, for: query)
            case let .waits(refused):
                isRefusal = refused || isRefusal == true
                set(.waiting, for: query)
            }
        }
        return isRefusal
    }

    /// The longest Atlas waits for Apple Ads before asking again, and how
    /// often it does.
    private static let longestWait: TimeInterval = 300
    private static let pauses = 5

    /// The words' popularity, with Apple Ads connected. After a pause Apple
    /// asked for, it goes on by itself.
    func readPopularity() async {
        guard let ads, ads.isConnected else { return }
        var wait: TimeInterval = 30, pausesLeft = Self.pauses
        while let error = await popularityProblem(with: ads) {
            guard !Task.isCancelled else { return }
            setPopularityError(error)
            guard case let .tooMany(retryAfter) = error, pausesLeft > 0 else { return }
            let seconds = min(max(retryAfter ?? wait, 1), Self.longestWait)
            guard await (try? Task.sleep(for: .seconds(seconds))) != nil else { return }
            pausesLeft -= 1
            wait *= 2
        }
        if !Task.isCancelled { setPopularityError(nil) }
    }

    /// Asks for every word that wasn't yet; why it couldn't, or nil.
    private func popularityProblem(with ads: AppleAdsStore) async -> AppleAdsError? {
        do throws(AppleAdsError) {
            try await ads.read((swap?.added ?? []) + words, in: country)
            // A newer month came with the last words: the first ones again.
            if words.contains(where: { score(of: $0) == .unread }) { try await ads.read(words, in: country) }
            return nil
        } catch {
            return error
        }
    }
}
