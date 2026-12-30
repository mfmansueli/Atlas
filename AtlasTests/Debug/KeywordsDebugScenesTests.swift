//
//  KeywordsDebugScenesTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Board 111's scenes: every id opens, and the sample counts are the
/// design's.
@MainActor
@Suite("KeywordsDebugScenes")
struct KeywordsDebugScenesTests {
    @Test(arguments: KeywordsDebugScenes.ids)
    func everySceneHasAView(id: String) {
        #expect(KeywordsDebugScenes.view(for: id) != nil)
        #expect(StorePageDebugScenes.view(for: id) == nil)
        let appleAds = KeywordsDebugScenes.appleAds(for: id)
        appleAds.load()
        #expect(appleAds.isConnected == KeywordsDebugScenes.connectedIDs.contains(id))
    }

    @Test func otherIDsAreLeftToTheirSections() {
        #expect(KeywordsDebugScenes.view(for: "store-editor") == nil)
        #expect(Set(KeywordsDebugScenes.ids).count == KeywordsDebugScenes.ids.count)
    }

    @Test(arguments: ["US", "GB"])
    func theCountsAreTheDesigns(country: String) async {
        let lookup = KeywordsSampleData.lookup()
        let table = country == "GB" ? KeywordsSampleData.unitedKingdom : KeywordsSampleData.unitedStates
        for (word, expected) in table {
            let query = StoreSearchQuery(word, country: country, kind: .iPhone)
            guard case let .found(answer) = await lookup.outcome(for: query) else {
                Issue.record("\(word) wasn't read")
                continue
            }
            let facts = WordFacts(word: word, answer: answer)
            #expect(facts.total == 10, "\(word)")
            #expect(facts.withManyRatings == expected.withManyRatings, "\(word)")
            #expect(facts.withWordInName == expected.withWordInName, "\(word)")
        }
    }

    @Test func theSampleKeywordsAreTheDesignsWords() {
        let words = Set(WordSwap.words(in: StorePageSampleData.remoteTexts[.englishUS]?[.keywords] ?? ""))
        #expect(words.union(["prompts"]) == Set(KeywordsSampleData.unitedStates.keys))
        #expect(WordSwap(from: words.joined(separator: ","), to: KeywordsSampleData.swappedKeywords) == WordSwap(removed: ["memories"], added: ["prompts"]))
    }
}
#endif
