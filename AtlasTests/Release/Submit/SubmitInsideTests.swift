//
//  SubmitInsideTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What's inside a review Apple has: waiting, rejected, and Take It Out's
/// question.
@Suite("Submit · What’s inside a review")
struct SubmitInsideTests {
    private typealias Fixtures = SubmitFixtures

    private static func facts(_ submission: VersionSubmission) -> SubmitFacts {
        Fixtures.facts([], version: nil, submissions: [submission])
    }

    private func inside(_ submission: VersionSubmission, facts change: (inout SubmitFacts) -> Void = { _ in }) -> SubmitContent {
        var facts = Self.facts(submission)
        change(&facts)
        return .inside(submission, facts: facts)
    }

    @Test func aWaitingReviewListsWhatsInIt() {
        let content = inside(Fixtures.together(mood: .readyForReview))
        #expect(content.title == "With Apple now")
        #expect(content.sentence == "Sent today.")
        #expect(content.rows.map(\.title) == ["Lumen 1.4", "Lumen Plus Family", "Lumen Plus Monthly", "Private diary", "Mood Calendar"])
        #expect(content.rows.map(\.tag?.text) == [nil, "Subscription", "Subscription", "Product page", "In-App Event"])
        #expect(content.note == .oneAnswer(5))
        #expect(content.buttons.map(\.title) == ["Cancel Submission…", "Done"])
        #expect(content.buttons.first?.role == .destructive)
    }

    @Test func aReviewAppleIsTakingOutCantBeCanceledAgain() {
        let content = inside(Fixtures.together("CANCELING", mood: .readyForReview))
        #expect(content.buttons.map(\.title) == ["Done"])
        #expect(content.sentence == "Apple is taking it out of review. That can take a few minutes.")
    }

    // MARK: - Rejected

    @Test func theRejectedItemComesFirst() throws {
        let content = inside(Fixtures.together("UNRESOLVED_ISSUES", others: .accepted, mood: .rejected))
        #expect(content.title == "Apple rejected 1 of 5")
        #expect(content.sentence == "The other 4 were accepted, but can’t go out until this is solved.")
        #expect(content.groups.compactMap(\.title) == ["Rejected", "Waiting"])
        let row = try #require(content.rows.first)
        #expect(row.title == "Mood Calendar")
        #expect(row.state == SubmitRow.Tag(text: "Rejected", style: .rejected))
        // Apple's API gives no reason: none is made up.
        #expect(row.lines.map(\.text) == ["Apple’s reason is in its message."])
        #expect(row.button?.action == .readMessage)
        #expect(content.rows.last?.lines.map(\.text) == ["Accepted. Waits for Mood Calendar."])
        #expect(content.note?.title == "In a hurry?")
        #expect(content.note?.button?.action == .askTakeOut("with", "with-4"))
        #expect(content.footer == "Nothing new can join this review.")
        #expect(content.buttons.map(\.title) == ["Close", "Submit Again", "Fix Mood Calendar…"])
        #expect(content.buttons.last?.action == .fix(.section(.inAppEvents, .showInAppEvents(eventID: "mood-v"))))
        #expect(content.buttons.filter { $0.role == .primary }.count == 1)
    }

    /// The version is what the review is for: it's sent again with its
    /// build, never taken out.
    @Test func aRejectedVersionCantBeTakenOut() throws {
        let submission = Fixtures.review("with", state: "UNRESOLVED_ISSUES", [
            (Fixtures.versionPart, .rejected), (Fixtures.part(Fixtures.diary), .accepted),
        ])
        let content = inside(submission) { $0.resubmitBuild = "213" }
        let row = try #require(content.rows.first)
        #expect(row.lines.map(\.text) == ["Submit Again sends build 213."])
        #expect(row.button?.action == .changeBuild)
        #expect(content.note?.title == "What Apple wrote")
        #expect(!content.rows.contains { row in if case .askTakeOut? = row.button?.action { true } else { false } })
    }

    /// Apple's API doesn't give its message: an account reads it in App
    /// Store Connect. The Sample App has no page there, so its sheet shows
    /// the made-up one.
    @Test func whatAppleWroteIsAPlaceInAnAccountAndAMessageInTheSample() {
        let submission = Fixtures.review("with", state: "UNRESOLVED_ISSUES", [(Fixtures.versionPart, .rejected)])
        let account = inside(submission) { $0.resubmitBuild = "213" }
        #expect(account.note?.text == "It’s in App Store Connect, under App Review.")
        #expect(account.note?.button?.action == .readMessage)

        let sample = inside(submission) {
            $0.resubmitBuild = "213"
            $0.sampleMessage = SampleRejection.message
        }
        #expect(sample.note?.title == "What Apple wrote")
        #expect(sample.note?.text == "“We couldn’t find where to buy \(SampleFacts.subscription).” Made up for the sample.")
        #expect(sample.note?.button == nil)
    }

    @Test func nothingRejectedInTheSampleOpensApplesSite() {
        let parts: [ReviewItemPart] = [Fixtures.versionPart, Fixtures.part(Fixtures.diary), Fixtures.part(Fixtures.mood)]
        for part in parts {
            let content = inside(Fixtures.review("alone", state: "UNRESOLVED_ISSUES", [(part, .rejected)])) { $0.sampleMessage = SampleRejection.message }
            #expect(!content.rows.contains { $0.button?.action == .readMessage }, "\(part.kind)")
            #expect(content.note?.button?.action != .readMessage, "\(part.kind)")
            #expect(!content.rows.flatMap(\.lines).contains { $0.text == "Apple’s reason is in its message." }, "\(part.kind)")
        }
    }

    @Test func severalRejectedItemsAreTakenOutOneByOne() {
        let submission = Fixtures.review("with", state: "UNRESOLVED_ISSUES", [
            (Fixtures.versionPart, .accepted), (Fixtures.part(Fixtures.diary), .rejected), (Fixtures.part(Fixtures.mood), .rejected),
        ])
        let content = inside(submission)
        #expect(content.title == "Apple rejected 2 of 3")
        #expect(content.note == nil)
        #expect(content.groups.first?.rows.map(\.button?.action) == [.askTakeOut("with", "with-1"), .askTakeOut("with", "with-2")])
    }

    @Test func oneThingAloneIsNamedInTheTitle() {
        let content = inside(Fixtures.review("alone", state: "UNRESOLVED_ISSUES", [(Fixtures.part(Fixtures.mood), .rejected)]))
        #expect(content.title == "Apple rejected Mood Calendar")
        #expect(content.sentence == "Fix it, then submit it again.")
        // Nothing would be left in the review.
        #expect(content.note == nil)
    }

    // MARK: - Take It Out

    @Test func takeItOutSaysWhatHappensToAll() throws {
        let submission = Fixtures.together("UNRESOLVED_ISSUES", others: .accepted, mood: .rejected)
        let item = try #require(submission.items.last)
        let content = SubmitContent.takeOut(item, of: submission, facts: Self.facts(submission))
        #expect(content.title == "Take Mood Calendar out?")
        #expect(content.sentence.contains("The other 4 are approved"))
        #expect(content.sentence.hasSuffix("Mood Calendar goes back to In-App Events, where you can fix it and send it again."))
        #expect(content.buttons.map(\.title) == ["Cancel", "Take It Out"])
        #expect(content.buttons.last?.action == .takeOut("with", item.id))
    }

    @Test func whatElseWasRejectedStillHoldsTheRest() throws {
        let submission = Fixtures.review("with", state: "UNRESOLVED_ISSUES", [
            (Fixtures.versionPart, .accepted), (Fixtures.part(Fixtures.diary), .rejected), (Fixtures.part(Fixtures.mood), .rejected),
        ])
        let item = try #require(submission.items.last)
        let content = SubmitContent.takeOut(item, of: submission, facts: Self.facts(submission))
        #expect(content.sentence.hasPrefix("The rest still waits for what else Apple rejected."))
    }

    // MARK: - What counts as one

    /// A new group goes with its subscription, artwork files are one thing,
    /// and what was taken out isn't there anymore.
    @Test func thingsAreCountedAsThePersonDoes() {
        let submission = Fixtures.review([
            (ReviewItemPart(kind: .subscriptionGroup, resourceID: "g1"), .readyForReview), (Fixtures.part(Fixtures.family), .readyForReview),
            (ReviewItemPart(kind: .image, resourceID: "a"), .readyForReview), (ReviewItemPart(kind: .video, resourceID: "b"), .readyForReview),
            (Fixtures.part(Fixtures.mood), .removed),
        ])
        #expect(Self.facts(submission).shownItems(of: submission).map(\.part.kind) == [.subscription, .image])
        #expect(Self.facts(submission).title(of: submission) == "Lumen Plus Family and 1 more")
    }
}
