//
//  WordsFixtures.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// Check Words over the fixture listing (English and German, 2.0 being
/// written), with a canned search and, when given, a fake Apple Ads.
@MainActor
struct WordsFixtures {
    static let keywords = "diary,mood,memories"
    static let changeID = StorePageContentFixtures.changeID(.englishUS, .keywords)

    let services = FakeStorePageServices()
    let queue = ChangeQueue()
    let suggestions = FieldSuggestionStore()
    let asked = AskedURLs()

    init(keywords: String = WordsFixtures.keywords) {
        for id in services.contents.keys {
            services.contents[id]?.texts[.englishUS, default: [:]][.keywords] = keywords
            // Without "prompts", the word the tests add.
            services.contents[id]?.texts[.englishUS, default: [:]][.subtitle] = "Private and gentle"
        }
        services.storeSearch = StoreSearchFixtures.lookup(asked: asked)
    }

    func page() async -> StorePageViewModel {
        let model = StorePageViewModel(app: StorePageContentFixtures.app, services: services, queue: queue, suggestions: suggestions)
        await model.load()
        // The built-in check has its own idea about the words.
        if let builtIn = model.shownSuggestion(.keywords, in: .englishUS, filter: .all) { model.dismissSuggestion(builtIn) }
        return model
    }

    func words(_ place: WordsPlace = WordsPlace(locale: .englishUS), ads: AppleAdsStore? = nil) async -> WordsViewModel {
        await WordsViewModel(page: page(), place: place, ads: ads)
    }

    func suggest(_ value: String, reason: String = "Lumen has daily prompts.") {
        suggestions.add(
            appID: StorePageContentFixtures.app.id, target: .storePage(.englishUS, .keywords), value: value, reason: reason,
            source: .assistant(client: "Claude Code")
        )
    }
}
