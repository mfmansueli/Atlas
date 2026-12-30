//
//  SubmitListTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// README-DS §21's "When" table: what the Submit sheet's list says and
/// what its button sends, one case at a time.
@Suite("Submit · The list")
struct SubmitListTests {
    private typealias Fixtures = SubmitFixtures

    private func content(_ facts: SubmitFacts) -> SubmitContent { SubmitListBuilder(facts: facts).content }

    private func submit(_ content: SubmitContent) -> SubmitButton? { content.buttons.first { $0.id == "submit" } }

    private func rows(_ content: SubmitContent, _ group: String) -> [String] {
        content.groups.first { $0.id == group }?.rows.map(\.title) ?? []
    }

    // MARK: - Everything ready

    @Test func everythingReadyComesChecked() throws {
        let content = content(Fixtures.facts())
        #expect(content.title == "Ready to submit")
        #expect(content.sentence == "Everything here can go to Apple in one review.")
        #expect(content.groups.compactMap(\.title) == ["Version", "Purchases", "Pages and events"])
        #expect(rows(content, "version") == ["Lumen 1.4 · build 212"])
        #expect(rows(content, "purchases") == ["Lumen Plus Family", "Lumen Plus Monthly"])
        #expect(rows(content, "pages") == ["Private diary", "Mood Calendar"])
        #expect(!content.rows.contains { row in if case .checkbox = row.lead { !row.isOn } else { false } })
        #expect(submit(content)?.title == "Submit 5 for Review")
        #expect(submit(content)?.role == .primary)
        #expect(content.note == .oneAnswer(5))
        #expect(content.footer == "Apple usually answers in a day.")
        let release = try #require(content.row("release"))
        #expect(release.title == "When Apple approves it")
        #expect(release.lines.map(\.text) == ["You release 1.4 yourself, a few people at a time"])
        #expect(release.button?.action == .changeRelease)
    }

    // MARK: - What Apple may reject it for

    @Test func whatAppleMayRejectIsOneLineThatNeverStopsSubmit() throws {
        #expect(content(Fixtures.facts()).caution == nil)
        var facts = Fixtures.facts()
        facts.riskCount = 4
        let content = content(facts)
        let caution = try #require(content.caution)
        #expect(caution.text == "Apple may reject 1.4 for 4 things")
        #expect(caution.button == SubmitRow.Button(title: "Show", action: .showRisks, isLink: true))
        #expect(submit(content)?.isEnabled == true)
        facts.riskCount = 1
        #expect(self.content(facts).caution?.text == "Apple may reject 1.4 for 1 thing")
    }

    /// They're about the version: nothing to say when it stays.
    @Test func theRisksLeaveWithTheVersion() {
        var facts = Fixtures.facts()
        facts.riskCount = 4
        facts.leftOut = [ReviewItem.id(.version, Fixtures.versionID)]
        #expect(content(facts).caution == nil)
        var missing = Fixtures.facts(version: nil)
        missing.riskCount = 4
        #expect(content(missing).caution == nil)
    }

    @Test func uncheckingStaysHereAndTheNumberFollows() throws {
        var facts = Fixtures.facts()
        facts.leftOut = [Fixtures.diary.id]
        let content = content(facts)
        let row = try #require(content.row(Fixtures.diary.id))
        #expect(!row.isOn)
        #expect(row.lines.last?.text == "Stays here. You can submit it later.")
        #expect(submit(content)?.title == "Submit 4 for Review")
        #expect(content.note == .oneAnswer(4))
        #expect(content.goingTotal == "4 selected")
    }

    @Test func aRowReadsItsNameKindAndState() {
        var facts = Fixtures.facts()
        #expect(content(facts).row(Fixtures.monthly.id)?.accessibilityText
            == "Lumen Plus Monthly, new texts, selected. Name and description in 3 languages. The price stays.")
        facts.leftOut = [Fixtures.monthly.id]
        #expect(content(facts).row(Fixtures.monthly.id)?.accessibilityText.hasPrefix("Lumen Plus Monthly, new texts, not selected.") == true)
    }

    @Test func aShortListIsOneGroup() {
        let content = content(Fixtures.facts([Fixtures.monthly]))
        #expect(content.groups.map(\.title) == ["Ready", nil])
        #expect(submit(content)?.title == "Submit 2 for Review")
    }

    @Test func theVersionAloneHasNoNote() {
        let content = content(Fixtures.facts([]))
        #expect(content.sentence == "Apple reviews it first, then people get it.")
        #expect(submit(content)?.title == "Submit 1 for Review")
        #expect(content.note == nil)
    }

    @Test func nothingCheckedCantBeSent() {
        var facts = Fixtures.facts([Fixtures.monthly])
        facts.leftOut = [Fixtures.monthly.id, ReviewItem.id(.version, Fixtures.versionID)]
        let button = submit(content(facts))
        #expect(button?.title == "Submit for Review")
        #expect(button?.isEnabled == false)
    }

    /// Without its version, only what can go alone goes.
    @Test func uncheckingTheVersionLeavesWhatNeedsOne() {
        var first = Fixtures.family
        first.needsVersion = true
        first.needsVersionReason = "Your first subscription has to go with a new version."
        var facts = Fixtures.facts([first, Fixtures.diary, Fixtures.mood])
        facts.leftOut = [ReviewItem.id(.version, Fixtures.versionID)]
        let content = content(facts)
        #expect(submit(content)?.title == "Submit 2 for Review")
        #expect(rows(content, "notInThisOne") == ["Lumen Plus Family"])
        #expect(content.row(first.id)?.lines.map(\.text) == ["Your first subscription has to go with a new version."])
        // And no release: the version isn't going.
        #expect(content.row("release") == nil)
        #expect(content.note?.title == "Checked against 1.3")
    }

    // MARK: - A problem

    @Test func aProblemGoesOnTopLockedWithItsFix() throws {
        var family = Fixtures.family
        family.problem = ReviewItem.Problem(
            text: "Apple needs a screenshot of the paywall.", fixTitle: "Add Screenshot…", destination: .section(.subscriptionPricing, nil)
        )
        let content = content(Fixtures.facts([family, Fixtures.monthly, Fixtures.diary, Fixtures.mood]))
        #expect(content.sentence == "4 can go now. 1 needs something first.")
        #expect(content.groups.first?.title == "Needs something first")
        let row = try #require(content.groups.first?.rows.first)
        #expect(row.lead == .checkbox(isOn: false, isEnabled: false))
        #expect(row.lines == [SubmitRow.Line(text: "Apple needs a screenshot of the paywall.", tone: .warning)])
        #expect(row.button == SubmitRow.Button(title: "Add Screenshot…", action: .fix(.section(.subscriptionPricing, nil))))
        #expect(submit(content)?.title == "Submit 4 for Review")
        #expect(content.footer == "Lumen Plus Family can go later.")
        #expect(content.groups.compactMap(\.title).contains("Ready"))
    }

    /// What App Store Connect refused moves on top too, and can be checked
    /// to try it again.
    @Test func aRefusedItemCanBeTriedAgain() throws {
        var facts = Fixtures.facts()
        facts.refusals = [Fixtures.mood.id: ReviewRefusal(revision: "").text]
        let content = content(facts)
        let row = try #require(content.groups.first?.rows.first)
        #expect(row.title == "Mood Calendar")
        #expect(row.lead == .checkbox(isOn: false, isEnabled: true))
        #expect(submit(content)?.title == "Submit 4 for Review")
    }

    // MARK: - Without a version

    @Test func theVersionThatIsntReadySitsUnderNotInThisOne() throws {
        let problem = ReviewItem.Problem(text: "What’s New is missing in Swedish.", destination: .section(.storePage, nil))
        let content = content(Fixtures.facts([Fixtures.monthly, Fixtures.diary, Fixtures.mood], version: Fixtures.version(problem: problem)))
        #expect(content.sentence == "These can go without a new version.")
        #expect(content.groups.compactMap(\.title) == ["Ready", "Not in this one"])
        let row = try #require(content.row(ReviewItem.id(.version, Fixtures.versionID)))
        #expect(row.title == "Lumen 1.4")
        #expect(row.lines.map(\.text) == ["What’s New is missing in Swedish."])
        #expect(row.button == SubmitRow.Button(title: "Finish 1.4", action: .finishVersion))
        #expect(submit(content)?.title == "Submit 3 for Review")
        #expect(content.note?.title == "Checked against 1.3")
        #expect(content.note?.text == "Apple tries these on the version people have now. 1.4 can go later, in its own review.")
    }

    /// A version only Atlas has can't be submitted before it's pushed.
    @Test func aVersionOnlyInAtlasSaysToPushItFirst() throws {
        var facts = Fixtures.facts([Fixtures.monthly], version: nil)
        facts.draft = "1.5"
        let content = content(facts)
        #expect(submit(content)?.title == "Submit 1 for Review")
        let row = try #require(content.row("draft"))
        #expect(row.title == "Lumen 1.5")
        #expect(row.lines.map(\.text) == ["It isn’t in App Store Connect yet. Push it first."])
        #expect(row.button == SubmitRow.Button(title: "Finish 1.5", action: .fix(.section(.storePage, .editNextVersion))))
        facts.items = []
        #expect(self.content(facts).sentence == "1.5 needs something first.")
    }

    @Test func withoutAnythingThereIsNothingToSubmit() {
        let content = content(Fixtures.facts([], version: nil))
        #expect(content.title == "Nothing to submit")
        #expect(content.buttons.map(\.title) == ["Done"])
        #expect(submit(content) == nil)
    }

    @Test func whatCouldntBeReadIsSaid() {
        var facts = Fixtures.facts([], version: nil)
        facts.hasUnread = true
        #expect(content(facts).sentence == "Atlas couldn’t read everything from App Store Connect. Try again.")
    }

    // MARK: - With Apple

    @Test func aSecondReviewGoesWithoutAVersion() {
        let sent = Fixtures.review([(Fixtures.versionPart, .readyForReview), (Fixtures.part(Fixtures.family), .readyForReview)])
        let content = content(Fixtures.facts([Fixtures.monthly, Fixtures.diary, Fixtures.mood], version: nil, submissions: [sent]))
        #expect(content.groups.compactMap(\.title) == ["With Apple now", "Ready, without a version"])
        #expect(rows(content, "withApple") == ["Lumen 1.4"])
        #expect(content.groups.first?.rows.first?.lines.map(\.text) == ["Sent today with Lumen Plus Family"])
        #expect(content.groups.first?.rows.first?.button?.action == .showInside("with"))
        #expect(content.note?.title == "Two reviews at most")
        #expect(submit(content)?.title == "Submit 3 for Review")
    }

    @Test func withBothPlacesTakenNewThingsWait() {
        let submissions = [
            Fixtures.review("with", state: "IN_REVIEW", [(Fixtures.versionPart, .readyForReview)]),
            Fixtures.review("alone", [(Fixtures.part(Fixtures.mood), .readyForReview), (Fixtures.part(Fixtures.monthly), .readyForReview)]),
        ]
        let content = content(Fixtures.facts([Fixtures.diary], version: nil, submissions: submissions))
        #expect(content.title == "Next in line")
        #expect(content.sentence == "Apple already has two reviews. New things wait here.")
        #expect(content.groups.compactMap(\.title) == ["With Apple now", "Waiting for a place"])
        let row = content.row(Fixtures.diary.id)
        #expect(row?.lead == .checkbox(isOn: false, isEnabled: false))
        #expect(row?.lines.last?.text == "Can go when one of the two ends.")
        #expect(content.footer == "Atlas tells you when one ends.")
        #expect(content.buttons.map(\.title) == ["Done"])
    }

    /// Items only: the version still has its own place.
    @Test func theVersionGoesWhileTheOtherReviewIsOpen() {
        let alone = Fixtures.review("alone", [(Fixtures.part(Fixtures.mood), .readyForReview)])
        let content = content(Fixtures.facts([Fixtures.diary], submissions: [alone]))
        #expect(content.sentence == "These can go in a second review, with 1.4.")
        #expect(submit(content)?.title == "Submit 2 for Review")
        #expect(content.note?.title == "Two reviews at most")
    }

    /// An open draft nobody sent doesn't take a place.
    @Test func anUnsentDraftTakesNoPlace() {
        let draft = Fixtures.review("draft", state: "READY_FOR_REVIEW", [(Fixtures.part(Fixtures.mood), .readyForReview)])
        let facts = Fixtures.facts([Fixtures.mood], version: nil, submissions: [draft])
        #expect(facts.withoutVersion == nil)
        #expect(submit(content(facts))?.title == "Submit 1 for Review")
    }

    /// Facts and a caution are read as two sentences.
    @Test func voiceOverPausesBetweenTheLines() {
        var mood = Fixtures.mood
        mood.caution = "Build 211 is older."
        #expect(content(Fixtures.facts([mood])).row(mood.id)?.accessibilityText.hasSuffix(" · 12 languages. Build 211 is older.") == true)
    }

    /// Two things are "both", not "all 2".
    @Test func twoThingsShareOneAnswer() {
        let content = content(Fixtures.facts([Fixtures.mood]))
        #expect(content.note?.title == "One answer for both")
        #expect(content.note?.text == "Apple approves them together. If it rejects one, the other waits for it.")
    }

    // MARK: - Sent first

    @Test func waitingChangesAreSaidOnTop() throws {
        var facts = Fixtures.facts()
        facts.sentFirst = SubmitSentFirst(count: 4, sections: ["Store Page", "App Information"])
        let row = try #require(content(facts).groups.first?.rows.first)
        #expect(content(facts).groups.first?.title == "Sent first")
        #expect(row.title == "4 changes from Review & Push")
        #expect(row.lines.map(\.text) == ["Store Page and App Information. Apple reviews them with 1.4."])
        #expect(row.button == SubmitRow.Button(title: "Read Them…", action: .readChanges, isLink: true))
        facts.leftOut = [ReviewItem.id(.version, Fixtures.versionID)]
        #expect(content(facts).row("sentFirst")?.lines.map(\.text) == ["Store Page and App Information. Atlas sends them first."])
        facts.sentFirst = nil
        #expect(content(facts).row("sentFirst") == nil)
    }

    /// Every button that sends is the only filled one.
    @Test func oneFilledButtonAtMost() {
        let sent = Fixtures.review([(Fixtures.versionPart, .readyForReview)])
        for facts in [Fixtures.facts(), Fixtures.facts([], version: nil), Fixtures.facts(submissions: [sent]), Fixtures.facts([Fixtures.mood], version: nil)] {
            #expect(content(facts).buttons.count { $0.role == .primary } == 1)
        }
    }
}
