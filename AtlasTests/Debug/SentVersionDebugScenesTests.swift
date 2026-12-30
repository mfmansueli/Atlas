//
//  SentVersionDebugScenesTests.swift
//  AtlasTests
//

#if DEBUG
import Testing
@testable import Atlas

/// Board 106's scenes on the pages beside the Store Page.
@MainActor
@Suite("SentVersionDebugScenes")
struct SentVersionDebugScenesTests {
    @Test(arguments: SentVersionDebugScenes.ids)
    func everySceneHasAView(id: String) {
        #expect(SentVersionDebugScenes.view(for: id) != nil)
        #expect(StoreVersionDebugScenes.view(for: id) == nil)
        #expect(SuggestionsDebugScenes.view(for: id) == nil)
    }

    @Test func screenshotsAndGeneralHaveTheSameStages() {
        func stages(_ prefix: String) -> [String: SampleReleasePhase] {
            let own = SentVersionDebugScenes.phases.filter { $0.key.hasPrefix(prefix) && !$0.key.hasPrefix("sh-video-") }
            return Dictionary(uniqueKeysWithValues: own.map { (String($0.key.dropFirst(prefix.count)), $0.value) })
        }
        #expect(stages("sh-") == stages("in-"))
        #expect(stages("sh-").count == 9)
        #expect(SentVersionDebugScenes.view(for: "sets") == nil)
    }
}
#endif
