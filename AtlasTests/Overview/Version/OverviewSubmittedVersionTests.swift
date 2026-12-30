//
//  OverviewSubmittedVersionTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// README-DS §19: the version card once Apple has the version.
@Suite("Overview · version card after submitting")
struct OverviewSubmittedVersionTests {
    private typealias Support = OverviewTestSupport

    private static let phases: [ReleasePhase] = [
        .waitingForReview, .inReview, .accepted, .rejected, .pendingDeveloperRelease, .pendingAppleRelease, .phased(day: 3, isPaused: false),
        .phased(day: 3, isPaused: true), .live,
    ]

    @Test(arguments: phases)
    func atMostOneButtonIsFilled(_ phase: ReleasePhase) {
        #expect(Support.content(phase).buttons.count(where: \.isPrimary) <= 1)
    }

    // MARK: - With Apple

    @Test func waitingAndInReviewOfferToCancel() {
        let waiting = Support.content(.waitingForReview)
        #expect(waiting.title == "1.2.2 is waiting for Apple")
        #expect(waiting.sentence == "Atlas tells you when Apple answers.")
        #expect(waiting.buttons.map(\.action) == [.release(.cancelSubmission)])
        #expect(Support.content(.inReview).title == "Apple is reviewing 1.2.2")
        #expect(Support.content(.inReview) { $0.canCancel = false }.buttons.first?.isEnabled == false)
        let sent = Support.content(.inReview) { $0.sentAt = Support.now }
        #expect(sent.sentence.hasPrefix("You sent it "))
    }

    @Test func aSubmissionBeingTakenBackHasNothingToClick() {
        let content = Support.content(.waitingForReview) { $0.isCanceling = true }
        #expect(content.title == "Apple is taking 1.2.2 out of review")
        #expect(content.buttons.isEmpty)
    }

    // MARK: - Rejected

    @Test func aRejectionNeverGuessesTheReason() {
        let content = Support.content(.rejected)
        #expect(content.title == "Apple rejected 1.2.2")
        #expect(content.sentence == "Paste Apple’s message, and Claude Code suggests what to fix.")
        #expect(content.buttons.map(\.action) == [.openAppStoreConnect, .pasteMessage])
        #expect(content.buttons.map(\.isPrimary) == [false, true])
        #expect(content.groups.flatMap(\.rows).map(\.action) == [.submitAgain])
        #expect(content.steps[1].state == .rejected)
    }

    @Test func whileTheMessageIsReadItSaysSo() {
        let content = Support.content(.rejected) { $0.isReadingRejection = true }
        #expect(content.sentence == "Claude Code is reading Apple’s message.")
        #expect(content.buttons.map(\.action) == [.openAppStoreConnect])
    }

    @Test func theFixesAreRowsThatGoWhereTheyreMade() {
        let report = RejectionReport(
            appID: Support.appID, versionString: "1.2.2", client: "Claude Code", receivedAt: Support.now, summary: "the demo account didn’t sign in.",
            fixes: [
                RejectionFix(id: "fix-1", title: "Update the demo account", line: "You type the password", place: .reviewInformation),
                RejectionFix(id: "fix-2", title: "Reply to App Review", line: "The answer is written; you send it", place: .reply),
            ]
        )
        let content = Support.content(.rejected) { $0.rejection = report }
        #expect(content.title == "Read 2 fixes, then submit 1.2.2 again")
        #expect(content.sentence == "Claude Code read Apple’s message: the demo account didn’t sign in.")
        #expect(content.buttons.map(\.action) == [.submitAgain])
        #expect(content.buttons.allSatisfy { !$0.isPrimary })
        #expect(content.groups.first?.rows.map(\.action) == [
            .destination(.section(.appInformation, .openAppInformationPage(.appReview))), .appStoreConnect,
        ])
        #expect(content.groups.first?.rows.allSatisfy { $0.tone == .ai } == true)
    }

    // MARK: - Approved and out

    @Test func anApprovedVersionIsReleasedByThePersonOrByApple() {
        let mine = Support.content(.pendingDeveloperRelease)
        #expect(mine.title == "Apple approved 1.2.2")
        #expect(mine.buttons.map(\.title) == ["Release 1.2.2…"])
        #expect(mine.buttons.map(\.action) == [.release(.releaseNow)])
        let apples = Support.content(.pendingAppleRelease)
        #expect(apples.sentence == "Apple is releasing it now.")
        #expect(apples.buttons.isEmpty)
        #expect(Support.content(.pendingAppleRelease) { $0.releaseDate = Support.now }.sentence.hasPrefix("Apple releases it on "))
    }

    /// "All items in the submission must be accepted before any can be
    /// published": accepted isn't approved.
    @Test func anAcceptedVersionIsntCalledApproved() {
        let content = Support.content(.accepted)
        #expect(content.title == "Apple accepted 1.2.2")
        #expect(content.sentence == "It isn’t out yet: something else you sent with it still needs a change.")
        #expect(content.buttons.map(\.action) == [.openAppStoreConnect])
    }

    @Test func aPhasedReleaseSaysTheShareAndPausesAfterAsking() {
        let rolling = Support.content(.phased(day: 3, isPaused: false))
        #expect(rolling.title == "1.2.2 is reaching people little by little")
        #expect(rolling.sentence == "Day 3 of 7: 5% of automatic updates. Anyone can download it.")
        #expect(rolling.buttons.map(\.title) == ["Pause…", "Release to Everyone"])
        #expect(ReleaseAction.pause.confirmation(version: "1.2.2") == "Pause the release of 1.2.2?")
        let paused = Support.content(.phased(day: 3, isPaused: true))
        #expect(paused.title == "1.2.2 is paused on day 3")
        #expect(paused.buttons.filter(\.isPrimary).map(\.action) == [.release(.resume)])
    }

    @Test func aLiveVersionNeedsNothing() {
        let content = Support.content(.live)
        #expect(content.title == "1.2.2 is on the App Store")
        #expect(content.sentence == "Everyone gets it now. Nothing needs you.")
        #expect(content.buttons.map(\.title) == ["See Reviews of 1.2.2", "Edit for 1.2.3"])
        #expect(content.buttons.map(\.action) == [.seeReviews, .editNextVersion])
        #expect(content.buttons.allSatisfy { !$0.isPrimary })
        #expect(content.steps.allSatisfy { $0.state == .done })
    }
}
