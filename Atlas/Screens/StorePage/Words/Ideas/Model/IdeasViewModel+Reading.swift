//
//  IdeasViewModel+Reading.swift
//  Atlas
//

import Foundation

// Asking Apple Ads for the lists, one after the other, and going on by
// itself after a pause Apple asked for.
extension IdeasViewModel {
    /// The longest Atlas waits before asking again, and how often it does.
    private static let longestWait: TimeInterval = 300
    private static let pauses = 5

    /// Asks for what isn't here yet, while the tab shows.
    func read() async {
        startOver()
        guard words.tab == .ideas, let ads, ads.isConnected else { return }
        var wait: TimeInterval = 30, pausesLeft = Self.pauses
        while let error = await problem(with: ads) {
            guard !Task.isCancelled else { return }
            guard case let .tooMany(retryAfter) = error, pausesLeft > 0 else {
                setPause(nil)
                for part in IdeasPart.allCases where !isHere(part) {
                    set(error, for: part)
                }
                return
            }
            let seconds = min(max(retryAfter ?? wait, 1), Self.longestWait)
            setPause(seconds)
            guard await (try? Task.sleep(for: .seconds(seconds))) != nil else { return }
            pausesLeft -= 1
            wait *= 2
        }
        if !Task.isCancelled { setPause(nil) }
    }

    /// Why Atlas has to stop, or nil. A list that fails on its own doesn't
    /// keep the others from coming; what the next question would get too
    /// does.
    private func problem(with ads: AppleAdsStore) async -> AppleAdsError? {
        for part in IdeasPart.allCases where !isHere(part) {
            do throws(AppleAdsError) {
                try await read(part, with: ads)
                set(nil, for: part)
            } catch {
                guard !Task.isCancelled else { return nil }
                switch error {
                case .notAllowed, .server: set(error, for: part)
                case .refused, .noAccount, .tooMany, .offline, .keychain: return error
                }
            }
            guard !Task.isCancelled else { return nil }
        }
        return nil
    }

    private func read(_ part: IdeasPart, with ads: AppleAdsStore) async throws(AppleAdsError) {
        switch part {
        case .words:
            try await ads.readIdeas(for: appID, in: words.country)
        case .scores:
            // The person's words too: Make Room… offers the lowest ones.
            try await readScores(of: textsToScore + words.words, with: ads)
        case .category:
            await readCategory()
            if let genre { try await ads.readMostSearched(in: genre, country: words.country) }
        case .phrases:
            try await ads.readPhrases(for: appID)
            try await readScores(of: textsToScoreForPhrases, with: ads)
        }
    }

    private func readScores(of texts: [String], with ads: AppleAdsStore) async throws(AppleAdsError) {
        let country = words.country
        try await ads.read(texts, in: country)
        // A newer month came with these: the older ones are asked for again.
        let all = textsToScore + texts
        if all.contains(where: { ads.score(of: $0, in: country) == .unread }) { try await ads.read(all, in: country) }
    }

    /// The app's own category, once. When App Store Connect doesn't say, the
    /// person can still choose one.
    private func readCategory() async {
        guard !isCategoryRead, pickedGenre == nil else { return }
        let id = words.page.nextContent?.ids.appInfoID
        var category: String?
        if let id { category = try? await words.page.services.primaryCategory(for: words.page.app, appInfoID: id) }
        guard !Task.isCancelled else { return }
        setCategory(category)
    }
}
