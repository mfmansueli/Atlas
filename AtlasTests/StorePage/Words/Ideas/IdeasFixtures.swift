//
//  IdeasFixtures.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// Ideas from Apple over the design's field (88 of 100) and a fake Apple
/// Ads with its words.
@MainActor
struct IdeasFixtures {
    nonisolated static let keywords = "journal,planner,diary,habit,mood,writing,gratitude,memories,mindful,self care,reflection"
    nonisolated static let scores = [
        "journal": 62, "planner": 60, "diary": 58, "habit": 55, "mood": 47, "writing": 44, "gratitude": 31, "memories": 29, "mindful": 22,
        "reflection": 18, "affirmations": 52, "notebook": 49, "prompts": 36, "daily": 34, "entries": 24, "mood tracker": 54, "tracker": 51,
        "daily journal": 47,
    ]
    nonisolated static let ideas = ["entries", "journal", "affirmations", "notebook", "prompts", "daily", "stickers"]

    let words: WordsFixtures
    let service = FakeAppleAdsService(scores: IdeasFixtures.scores)

    init(keywords: String = IdeasFixtures.keywords) {
        words = WordsFixtures(keywords: keywords)
        for id in words.services.contents.keys {
            words.services.contents[id]?.texts[.englishUS, default: [:]][.name] = "Lumen: Daily Journal"
            words.services.contents[id]?.texts[.englishUS, default: [:]][.subtitle] = "A quiet page every night"
        }
        words.services.primaryCategory = "LIFESTYLE"
    }

    /// The tab, connected and not read yet.
    func tab(country: String? = nil) async throws -> IdeasViewModel {
        await service.set(ideas: Self.ideas)
        await service.set(phrases: ["mood tracker", "daily journal"])
        await service.set(list: [AppleAdsIdea(text: "recipes", popularity: 83), AppleAdsIdea(text: "journal", popularity: 62)], for: .lifestyle)
        let place = WordsPlace(locale: .englishUS, country: country, tab: .ideas)
        return try await IdeasViewModel(words: words.words(place, ads: AppleAdsFixtures.connectedStore(service)))
    }
}
