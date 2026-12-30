//
//  AppleShortTextsModelTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// "Write with Apple's model" on Store Page.
@MainActor
@Suite("Apple's short texts")
struct AppleShortTextsModelTests {
    private let page = FakeAppleShortTexts()
    private let suggestions = FieldSuggestionStore()

    private func model(_ apple: DebugAppleTextModel) -> AppleShortTextsModel {
        let center = AppleModelCenter(model: apple)
        center.isChosen = true
        return AppleShortTextsModel(center: center, page: page, suggestions: suggestions, appID: "0450000001", area: .storePage)
    }

    @Test func itWritesEachLanguageAsASuggestion() async {
        let model = model(DebugAppleTextModel(state: .ready))
        #expect(model.leftOutText == nil)
        #expect(await model.write() == .written)
        #expect(page.added.map(\.locale) == ["en-US", "de-DE", "ja"])
        #expect(page.added.allSatisfy { $0.field == ListingField.promotionalText.rawValue })
        #expect(page.clients == [AppleModelSource.client])
        #expect(suggestions.request?.client == AppleModelSource.client)
        #expect(suggestions.request?.total == 3)
        #expect(model.phase == .ready)
    }

    @Test func languagesItDoesntWriteAreNamedFirst() async throws {
        let model = model(DebugAppleTextModel(state: .ready, leavesOut: ["ja"]))
        #expect(model.requests.map(\.localeCode) == ["en-US", "de-DE"])
        #expect(try #require(model.leftOutText).contains("Japanese"))
        _ = await model.write()
        #expect(!page.added.contains { $0.locale == "ja" })
    }

    @Test func itWaitsForTheModel() async {
        let model = model(DebugAppleTextModel(state: .gettingReady))
        #expect(!model.canWrite)
        #expect(model.waitingText == "Waiting for Apple’s model")
        #expect(await model.write() == .cancelled)
        #expect(page.added.isEmpty)
    }

    @Test func nothingNewEndsWithoutARequest() async {
        page.newOnes = 0
        let outcome = await model(DebugAppleTextModel(state: .ready)).write()
        #expect(outcome == .nothing("Apple’s model wrote nothing new to suggest."))
        #expect(suggestions.request == nil)
    }

    @Test func aModelThatRefusesSuggestsNothing() async {
        page.newOnes = nil
        let outcome = await model(DebugAppleTextModel(state: .ready, error: .refused)).write()
        #expect(outcome != .written)
        #expect(page.added.isEmpty)
    }

    @Test func aTextTooLongOrAgainstARuleIsntUsed() {
        let request = page.texts[0]
        #expect(AppleShortTextsModel.isUsable("Write three lines every evening.", for: request))
        #expect(!AppleShortTextsModel.isUsable(String(repeating: "a", count: 171), for: request))
        #expect(!AppleShortTextsModel.isUsable("Free for a week on Android.", for: request))
        #expect(!AppleShortTextsModel.isUsable("", for: request))
    }

    @Test func theToastSaysAppleWroteThem() {
        var request = AssistantSuggestionRequest(
            appID: "0450000001", area: .storePage, client: AppleModelSource.client, prompt: "", startedAt: .now
        )
        request.received = 3
        #expect(request.finishedText.hasPrefix("Apple’s model wrote 3 suggestions."))
    }

    @Test(arguments: AppleTextsDebugScenes.ids)
    func everySceneHasAView(id: String) {
        #expect(AppleTextsDebugScenes.view(for: id) != nil)
    }

    @Test(arguments: SetupDebugScenes.ids)
    func everySetupSceneHasAView(id: String) {
        #expect(SetupDebugScenes.view(for: id) != nil)
    }
}
