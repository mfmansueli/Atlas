//
//  AppleModelCenterTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// "Apple, on this Mac": off until the person chooses it, and what it's
/// asked for in each state.
@MainActor
@Suite("Apple's model")
struct AppleModelCenterTests {
    private func center(_ state: AppleModelState, defaults: UserDefaults? = nil) -> AppleModelCenter {
        AppleModelCenter(model: DebugAppleTextModel(state: state), defaults: defaults)
    }

    @Test func nothingWritesUntilItsChosen() {
        let center = center(.ready)
        #expect(!center.wantsReplies)
        #expect(!center.wantsSummaries)
        #expect(!center.writesReplies)
    }

    @Test func besideAnAssistantEachPartIsItsOwnChoice() {
        let center = center(.ready)
        center.alsoWritesReplies = true
        #expect(center.writesReplies)
        #expect(!center.writesSummaries)
        #expect(!center.isChosen)
    }

    @Test func aModelStillGettingReadyWaits() {
        let center = center(.gettingReady)
        center.isChosen = true
        #expect(!center.writesReplies)
        #expect(center.isWaitingForReplies)
        #expect(center.isWaitingForSummaries)
    }

    @Test(arguments: [AppleModelState.off, .unsupported, .unavailable])
    func aMacThatCantSaysWhyAndCantBeChosen(state: AppleModelState) {
        #expect(!state.canBeChosen)
        #expect(state.badge == nil)
        #expect(state.line?.isEmpty == false)
        let center = center(state)
        center.isChosen = true
        #expect(!center.writesReplies)
        #expect(!center.isWaitingForReplies, "Nothing is coming")
    }

    @Test func theChoiceIsKept() throws {
        let name = "AppleModelCenterTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let first = center(.ready, defaults: defaults)
        first.isChosen = true
        first.alsoWritesSummaries = true
        let relaunched = center(.ready, defaults: defaults)
        #expect(relaunched.isChosen)
        #expect(relaunched.alsoWritesSummaries)
        #expect(!relaunched.alsoWritesReplies)
    }

    /// What was "Built-in only" stays nobody: nothing starts writing.
    @Test func builtInOnlyBecomesNobody() {
        let translation = TranslationPreferences(defaults: nil, secrets: InMemorySecretStore())
        let center = center(.ready)
        #expect(SuggestionWriter.current(translation: translation, apple: center) == nil)
        for writer in SuggestionWriter.allCases {
            writer.choose(translation: translation, apple: center)
            #expect(SuggestionWriter.current(translation: translation, apple: center) == writer)
            #expect(center.isChosen == (writer == .apple))
        }
    }

    @Test func itsNameIsKeptWithWhatItWrote() {
        #expect(AppleModelSource.isSource(AppleModelSource.client))
        #expect(!AppleModelSource.isSource("Claude Code"))
        #expect(SuggestionSource.assistant(client: AppleModelSource.client).title == "Apple, on this Mac")
        #expect(ChangeSource.assistant(client: AppleModelSource.client).monogram == AppleModelSource.monogram)
    }

    @Test(arguments: ["co-key", "co-apple", "co-aioff", "co-load", "co-noai", "set-assistants-apple", "sp-apple", "rv-apple", "apps"])
    func scenesNeverAskThisMacsModel(id: String) {
        #expect(AppleModelDebugScenes.center(for: id).model is DebugAppleTextModel)
    }
}
