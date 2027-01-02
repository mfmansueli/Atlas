//
//  IdeasDebugScenesTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Board 121's scenes: every id opens, connected but the first, and the
/// field has the design's count.
@MainActor
@Suite("IdeasDebugScenes")
struct IdeasDebugScenesTests {
    @Test(arguments: IdeasDebugScenes.ids)
    func everySceneHasAView(id: String) {
        #expect(IdeasDebugScenes.view(for: id) != nil)
        #expect(KeywordsDebugScenes.view(for: id) == nil)
        let appleAds = KeywordsDebugScenes.appleAds(for: id)
        appleAds.load()
        #expect(appleAds.isConnected == (id != "id-off"))
    }

    @Test func otherIDsAreLeftToTheirSections() {
        #expect(IdeasDebugScenes.view(for: "kw-ads") == nil)
        #expect(Set(IdeasDebugScenes.ids).count == IdeasDebugScenes.ids.count)
    }

    @Test func theFieldIsTheDesigns() {
        #expect(KeywordAnalysis.limit.count(IdeasDebugData.keywords) == 88)
        #expect(IdeaRoom(adding: ["prompts"], to: IdeasDebugData.keywords).count == 96)
        #expect(IdeaRoom(adding: ["notebook"], to: IdeasDebugData.keywords).count == 97)
    }

    @Test func thePauseComesAfterFourWords() async throws {
        let appleAds = IdeasDebugScenes.appleAds(for: "id-limit")
        try await appleAds.readIdeas(for: "1", in: "US")
        #expect(appleAds.ideas(for: "1", in: "US")?.count == 4)
        await #expect(throws: AppleAdsError.tooMany(retryAfter: 60)) { try await appleAds.readPhrases(for: "1") }
    }
}
#endif
