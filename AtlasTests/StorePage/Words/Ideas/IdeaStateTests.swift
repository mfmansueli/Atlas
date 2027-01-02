//
//  IdeaStateTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What can be done with one of Apple's words, and how VoiceOver says it.
@Suite("IdeaState")
struct IdeaStateTests {
    private func state(_ word: String, keywords: String, sent: String? = nil, canEdit: Bool = true) -> IdeaState {
        IdeaState(word, in: IdeaField(
            keywords: keywords, sent: sent ?? keywords, name: "Lumen: Daily Journal", subtitle: "A quiet page every night", canEdit: canEdit
        ))
    }

    @Test func aWordTheAppHasSaysWhere() {
        #expect(state("Journal", keywords: "journal,mood") == .inField, "The field first, though the name has it too")
        #expect(state("prompts", keywords: "mood,prompts", sent: "mood") == .added)
        #expect(state("daily", keywords: "mood") == .inName)
        #expect(state("quiet", keywords: "mood") == .inSubtitle)
        #expect(state("care", keywords: "self care") == .inField, "One of a keyword's words")
        #expect(state("daily", keywords: "mood", canEdit: false) == .inName)
        #expect(state("prompts", keywords: "mood", canEdit: false) == .locked)
    }

    /// 100 with the comma still fits; 101 doesn't.
    @Test func theCommaCounts() {
        let field = String(repeating: "a", count: 92)
        #expect(state("prompts", keywords: field) == .fits)
        #expect(state("prompts", keywords: field + "a") == .needsRoom)
        #expect(IdeaRoom(adding: ["prompts"], to: field + ",").count == 100, "A comma at the end isn't counted twice")
        #expect(IdeaRoom(adding: ["prompts"], to: "").needed == 7)
    }

    @Test(arguments: [
        ("journal", 62, IdeaState.inField, "journal, popularity 62, in your field"),
        ("daily", 34, .inName, "daily, popularity 34, in the app’s name"),
        ("notebook", 49, .fits, "notebook, popularity 49, not in your field. Add"),
        ("entries", 24, .needsRoom, "entries, popularity 24, doesn’t fit. Make room"),
    ])
    func voiceOverSaysTheRowAtOnce(word: String, score: Int, state: IdeaState, speech: String) {
        #expect(IdeaRow(word: word, score: .value(score), state: state).speech == speech)
    }

    @Test func aWordWithoutAScoreGoesLast() {
        let rows = [("calm", AppleAdsScore.none), ("entries", .value(24)), ("quiet", .none), ("diary", .value(58))]
        let ordered = IdeaRow.inOrder(rows.map { IdeaRow(word: $0.0, score: $0.1, state: .fits) })
        #expect(ordered.map(\.word) == ["diary", "entries", "calm", "quiet"])
        #expect(ordered[2].speech.hasPrefix("calm, no popularity score"))
    }
}
