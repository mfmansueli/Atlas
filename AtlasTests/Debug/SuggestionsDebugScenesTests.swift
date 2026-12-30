//
//  SuggestionsDebugScenesTests.swift
//  AtlasTests
//

#if DEBUG
import Testing
@testable import Atlas

/// Board 17's DEBUG scenes resolve, and their sample suggestions are the
/// design's.
@MainActor
@Suite("SuggestionsDebugScenes")
struct SuggestionsDebugScenesTests {
    @Test(arguments: SuggestionsDebugScenes.ids)
    func everySceneResolves(_ id: String) {
        #expect(SuggestionsDebugScenes.view(for: id) != nil)
        WorkspaceAutopilotBar.debugShowsPopover = false
        AssistantSetupSheet.debugStep = nil
    }

    @Test func unknownIDsAreLeftToOtherAreas() {
        #expect(SuggestionsDebugScenes.view(for: "overview") == nil)
        #expect(SuggestionsDebugScenes.view(for: "sp-unknown") == nil)
    }

    @Test func theSampleStoreHasTheAssistantsAndTheProvidersSuggestions() {
        let store = SuggestionsSampleData.store()
        let lumen = SuggestionsSampleData.appID
        #expect(store.open(for: lumen, area: .storePage).count == 5)
        #expect(store.open(for: lumen, area: .appInformation).count == 3)
        #expect(store.open(for: lumen, filter: .aiProvider).count == 1)
        #expect(SuggestionsSampleData.store(includesAssistant: false).suggestions.isEmpty)
    }

    @Test func theStreamingStoreHasTwoOfFourArrived() {
        let request = SuggestionsSampleData.streamingStore().request
        #expect(request?.received == 2)
        #expect(request?.total == 4)
    }
}
#endif
