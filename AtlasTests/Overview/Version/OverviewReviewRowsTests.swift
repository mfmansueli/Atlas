//
//  OverviewReviewRowsTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// README-DS §28: the version card's rows about App Review. "Can go without
/// 1.4" while the version can't go, "In a second review" beside its own,
/// what went with it in the title, and a version only Atlas has. The title
/// is always about the version.
@Suite("Overview · what goes to App Review")
struct OverviewReviewRowsTests {
    private typealias Support = OverviewTestSupport
    private typealias Fixtures = SubmitFixtures

    private func content(_ phase: ReleasePhase, _ change: (inout OverviewVersionFacts) -> Void) -> OverviewVersionContent {
        Support.content(phase) { facts in
            facts.version = "1.4"
            facts.liveVersion = "1.3"
            facts.submit = Fixtures.facts()
            change(&facts)
        }
    }

    private func group(_ id: String, in content: OverviewVersionContent) -> OverviewRowGroup? {
        content.groups.first { $0.id == id }
    }

    // MARK: - Can go without 1.4

    @Test func whatsReadyGoesWithoutAVersionThatIsnt() throws {
        let swedish = SubmissionBlocker.whatsNew(missing: [.swedish])
        let content = content(.prepare) {
            $0.blockers = [swedish]
            $0.whatsNewWriter = "Claude Code"
            $0.submit = Fixtures.facts([Fixtures.monthly, Fixtures.diary, Fixtures.mood])
        }
        #expect(content.title == "Add What’s New in Swedish to submit 1.4")
        #expect(content.sentence == "Apple needs it in every language. Claude Code already wrote it.")
        let alone = try #require(group("alone", in: content))
        #expect(alone.title == "Can go without 1.4")
        #expect(alone.rows.map(\.title) == ["3 more things are ready"])
        #expect(alone.rows[0].line == "Lumen Plus Monthly, Private diary, and Mood Calendar")
        #expect(alone.rows[0].action == .submit(.list))
    }

    /// Submit for Review… lists them already.
    @Test func aVersionThatCanGoHasNoRow() {
        #expect(group("alone", in: content(.prepare) { _ in }) == nil)
    }

    @Test func oneThingIsNamedAndTheGroupSaysWhenNoVersionIsOnItsWay() throws {
        let content = content(.live) { $0.submit = Fixtures.facts([Fixtures.mood], version: nil) }
        let alone = try #require(group("alone", in: content))
        #expect(alone.title == "Can go without a new version")
        #expect(alone.rows.map(\.title) == ["Mood Calendar is ready"])
        #expect(alone.rows[0].line == "In-App Event")
    }

    @Test func whatNeedsAVersionIsntOffered() {
        var family = Fixtures.family
        family.needsVersion = true
        let content = content(.live) { $0.submit = Fixtures.facts([family], version: nil) }
        #expect(group("alone", in: content) == nil)
    }

    // MARK: - With Apple

    @Test func whatWentWithTheVersionIsCounted() {
        let together = Fixtures.together("IN_REVIEW", mood: .readyForReview)
        let content = content(.inReview) {
            $0.submission = together
            $0.submit = Fixtures.facts([], version: nil, submissions: [together])
        }
        #expect(content.title == "Apple is reviewing 1.4 and 4 more")
        #expect(content.buttons.map(\.action) == [.release(.cancelSubmission), .submit(.inside("with"))])
        #expect(content.buttons.map(\.title) == ["Cancel Submission…", "See What’s Inside"])
        #expect(group("secondReview", in: content) == nil)
    }

    @Test func rightAfterSubmitItSaysJustNow() {
        let together = Fixtures.together(mood: .readyForReview)
        let content = content(.waitingForReview) {
            $0.submission = together
            $0.submit = Fixtures.facts([], version: nil, submissions: [together])
            $0.submit?.justSentID = together.id
        }
        #expect(content.title == "1.4 and 4 more are waiting for Apple", "Apple hasn’t started")
        #expect(content.sentence == "Sent a moment ago. Atlas tells you when Apple answers.")
    }

    @Test func aSecondReviewIsItsOwnRow() throws {
        let with = Fixtures.review("with", [(Fixtures.versionPart, .readyForReview)])
        let alone = Fixtures.review("alone", [Fixtures.mood, Fixtures.monthly, Fixtures.diary].map { (Fixtures.part($0), .readyForReview) })
        let content = content(.inReview) {
            $0.submission = with
            $0.submit = Fixtures.facts([], version: nil, submissions: [with, alone])
        }
        #expect(content.title == "Apple is reviewing 1.4")
        let second = try #require(group("secondReview", in: content))
        #expect(second.title == "In a second review")
        #expect(second.rows.map(\.title) == ["3 things without a version"])
        #expect(second.rows[0].action == .submit(.inside("alone")))
    }

    @Test func aRejectedThingWithoutAVersionIsSaid() throws {
        let alone = Fixtures.review("alone", state: "UNRESOLVED_ISSUES", [(Fixtures.part(Fixtures.mood), .rejected)])
        let content = content(.live) { $0.submit = Fixtures.facts([], version: nil, submissions: [alone]) }
        #expect(content.title == "1.4 is on the App Store")
        let second = try #require(group("secondReview", in: content))
        #expect(second.title == "With Apple now")
        #expect(second.rows.map(\.title) == ["Apple rejected Mood Calendar"])
        #expect(second.rows[0].tone == .warn)
    }

    // MARK: - Its answer

    @Test func anAcceptedVersionSaysWhatHoldsIt() {
        let together = Fixtures.together("UNRESOLVED_ISSUES", others: .accepted, mood: .rejected)
        let content = content(.accepted) {
            $0.submission = together
            $0.submit = Fixtures.facts([], version: nil, submissions: [together])
        }
        #expect(content.title == "Apple rejected Mood Calendar")
        #expect(content.sentence == "1.4 was accepted, but it waits for this.")
        #expect(content.buttons.map(\.action) == [.submit(.inside("with"))])
        #expect(content.buttons.map(\.isPrimary) == [true])
    }

    @Test func whatWasApprovedWithItIsCounted() {
        let sent = Fixtures.review("with", state: "COMPLETE", [
            (Fixtures.versionPart, .approved), (Fixtures.part(Fixtures.family), .approved), (Fixtures.part(Fixtures.monthly), .approved),
            (Fixtures.part(Fixtures.diary), .approved), (Fixtures.part(Fixtures.mood), .removed),
        ])
        let content = content(.pendingDeveloperRelease) {
            $0.submission = sent
            $0.submit = Fixtures.facts([], version: nil)
        }
        #expect(content.title == "Apple approved 1.4 and 3 more")
        #expect(content.sentence == "1.4 isn’t out yet: you chose to release it yourself.")
        #expect(content.buttons.map(\.title) == ["Release 1.4…"])
    }

    // MARK: - A version only Atlas has

    /// README-DS §20: the card is about the version being written, like the
    /// sidebar and the pages.
    @Test func aVersionOnlyInAtlasIsTheOneBeingWritten() throws {
        let content = Support.content {
            $0.version = "1.5"
            $0.liveVersion = "1.4"
            $0.isOnlyHere = true
            $0.waitingChanges = 3
            $0.submit = Fixtures.facts([Fixtures.mood], version: nil)
        }
        #expect(content.steps.first { $0.state == .current }?.title == "Get it ready")
        #expect(content.title == "You’re writing 1.5")
        #expect(content.sentence == "1.4 stays on the App Store. Push 1.5 before you submit it.")
        #expect(content.buttons.map(\.title) == ["See Reviews of 1.4", "Finish 1.5"])
        #expect(content.buttons.map(\.action) == [.seeReviews, .editNextVersion])
        #expect(content.buttons.map(\.isPrimary) == [false, true])
        let push = try #require(group("needs", in: content)?.rows.first)
        #expect(push.title == "Push 1.5 to App Store Connect")
        #expect(push.line == "3 changes are in Review & Push")
        #expect(push.action == .effect(.reviewPush))
        #expect(group("alone", in: content)?.title == "Can go without 1.5")
    }

    @Test func aFirstVersionOnlyInAtlasHasNoReviewsToSee() {
        let content = Support.content {
            $0.liveVersion = nil
            $0.isOnlyHere = true
        }
        #expect(content.sentence == "Push it before you submit it.")
        #expect(content.buttons.map(\.action) == [.editNextVersion])
        #expect(group("needs", in: content)?.rows.first?.line == "What you made for it is on this Mac")
    }
}
