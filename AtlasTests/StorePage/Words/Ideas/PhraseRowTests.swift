//
//  PhraseRowTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// A phrase from Apple: the words the app has, and only the others to add.
@Suite("PhraseRow")
struct PhraseRowTests {
    private func row(_ phrase: String, keywords: String = "journal,mood,self care", canEdit: Bool = true) -> PhraseRow {
        PhraseRow(phrase, score: .value(54), in: IdeaField(
            keywords: keywords, sent: keywords, name: "Lumen: Daily Journal", subtitle: "A quiet page every night", canEdit: canEdit
        ))
    }

    @Test func onlyTheMissingWordIsAdded() {
        let tracker = row("Mood Tracker")
        #expect(tracker.had == ["mood"])
        #expect(tracker.missing == ["tracker"])
        #expect(tracker.state == .fits)
        #expect(tracker.text == "You have “mood”")
        #expect(tracker.addTitle == "Add “tracker”")
        #expect(tracker.speech == "Mood Tracker, popularity 54. You have “mood”. Add “tracker”")
    }

    /// The name and the subtitle count, and so does a word of “self care”.
    @Test func aPhraseTheAppHasNeedsNothing() {
        #expect(row("daily journal").state == .nothingToAdd)
        #expect(row("daily journal").text == "You have both words")
        #expect(row("care journal page").text == "You have all its words")
        #expect(row("daily journal").speech == "daily journal, popularity 54. You have both words. Nothing to add")
    }

    @Test func severalMissingWordsAreNamedAndAddedTogether() {
        let five = row("five minute journal")
        #expect(five.missing == ["five", "minute"])
        #expect(five.addTitle == "Add 2 Words")
        #expect(five.text == "You have “journal” · Needs “five” and “minute”")
        #expect(row("sleep sounds").text == "Needs “sleep” and “sounds”")
    }

    /// Apple asks to leave “app”, “the” and “to” out of the keywords.
    @Test func wordsAppleAsksToLeaveOutArentAdded() {
        #expect(row("the mood app").state == .nothingToAdd)
        #expect(row("the mood app").text == "Apple asks to leave out “the” and “app”")
        #expect(row("mood tracker app").missing == ["tracker"])
    }

    @Test func itSaysWhenItDoesntFit() {
        let full = "mood," + String(repeating: "a", count: 90)
        #expect(row("mood tracker", keywords: full).state == .needsRoom)
        #expect(row("mood tracker", keywords: full).speech.hasSuffix("Doesn’t fit. Make room"))
        #expect(row("mood tracker", canEdit: false).state == .locked)
    }
}
