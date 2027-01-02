//
//  SubmitSheetModelTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The Submit sheet's pages over Lumen Journal 1.4: what it opens on, the
/// questions before the list, the build and the release kept only with
/// their button, and where each page goes back to.
@MainActor
@Suite("Submit · The sheet's pages")
struct SubmitSheetModelTests {
    private let fixtures = ReleaseModelFixtures()
    private let family = ReviewItem.id(.subscription, "family")

    private func sheet(
        _ intent: SubmitIntent = .version, _ phase: SampleReleasePhase = .prepare, isWhatsNewComplete: Bool = true, encryption: EncryptionAnswer? = .exempt
    ) async -> SubmitSheetModel {
        let (release, _) = await fixtures.model(phase, isWhatsNewComplete: isWhatsNewComplete, encryption: encryption)
        let sheet = SubmitSheetModel(release: release, intent: intent)
        await sheet.start()
        return sheet
    }

    // MARK: - Where it opens

    @Test func aVersionThatCanGoOpensOnTheList() async {
        let sheet = await sheet()
        #expect(sheet.page == .list)
        #expect(!sheet.isReading)
        #expect(sheet.content != nil)
    }

    @Test func showClosesTheSheetForTheOverviewsList() async {
        let (release, _) = await fixtures.model(isWhatsNewComplete: true, encryption: .exempt)
        let sheet = SubmitSheetModel(release: release, intent: .version) { _ in 2 }
        await sheet.start()
        #expect(sheet.content?.caution?.text.hasSuffix("for 2 things") == true)
        await sheet.perform(.showRisks)
        #expect(sheet.exit == .risks)
    }

    @Test func whatCanGoWithoutTheVersionOpensTheListWithoutQuestions() async {
        let sheet = await sheet(.list, isWhatsNewComplete: false, encryption: nil)
        #expect(sheet.page == .list)
        #expect(sheet.questions.isEmpty)
    }

    @Test func aPageOrAnEventOpensOnItsRow() async {
        fixtures.release.reviewSnapshot = SampleReviewSnapshots.snapshot()
        let sheet = await sheet(.item(family))
        #expect(sheet.page == .list)
        #expect(sheet.firstRowID == family)
        #expect(sheet.release.submitFacts.goingItems.contains { $0.id == family })
    }

    @Test func seeWhatsInsideOpensTheReviewAndClosesWithIt() async {
        fixtures.release.reviewSnapshot = SampleReviewSnapshots.snapshot(submissions: [SampleReviewSnapshots.together(state: "WAITING_FOR_REVIEW")])
        let sheet = await sheet(.inside(nil), .waiting)
        #expect(sheet.page == .inside(SampleReviewSnapshots.withVersionID))
        await sheet.leave()
        #expect(sheet.exit == .close)
    }

    @Test func fromTheListAReviewGoesBackToIt() async {
        fixtures.release.reviewSnapshot = SampleReviewSnapshots.snapshot(submissions: [SampleReviewSnapshots.alone])
        let sheet = await sheet(.list)
        await sheet.perform(.showInside(SampleReviewSnapshots.withoutVersionID))
        #expect(sheet.page == .inside(SampleReviewSnapshots.withoutVersionID))
        await sheet.leave()
        #expect(sheet.page == .list)
        #expect(sheet.exit == nil)
    }

    /// The age rating's questions aren't read yet: Submit… waits for them
    /// instead of showing the list first.
    @Test func submitWaitsForTheVersionsQuestions() async {
        let (release, _) = await fixtures.model(isWhatsNewComplete: true, encryption: .exempt)
        release.readAppInformation = {}
        #expect(!SubmitSheetModel(release: release, intent: .list).isReading)
        let sheet = SubmitSheetModel(release: release, intent: .version)
        #expect(sheet.isReading)
        await sheet.start()
        #expect(!sheet.isReading)
    }

    // MARK: - What it's reading

    /// Waits until `condition`, for a second at most.
    private func wait(until condition: () -> Bool) async throws {
        for _ in 0..<100 where !condition() { try await Task.sleep(for: .milliseconds(10)) }
        try #require(condition())
    }

    @Test func theFirstReadTicksEachPartAsItArrives() async throws {
        let (release, _) = await fixtures.model(isWhatsNewComplete: true, encryption: .exempt)
        release.review = nil
        release.reviewReadAt = nil
        release.reviewStepsRead = []
        let (end, arrives) = AsyncStream.makeStream(of: Void.self)
        fixtures.release.reviewHold = ([.submissions, .pages], end)
        let sheet = SubmitSheetModel(release: release, intent: .version)
        #expect(sheet.isReading)
        #expect(sheet.readSteps.isEmpty)
        let start = Task { await sheet.start() }
        try await wait { sheet.readSteps == [.version, .questions, .events, .submissions, .pages] }
        #expect(SubmitReadingStep.count(sheet.readSteps) == "5 of 7")
        #expect(sheet.isReading)
        arrives.finish()
        await start.value
        #expect(!sheet.isReading)
        #expect(sheet.page == .list)
    }

    /// What the Overview is reading when Submit… is pressed isn't read twice.
    @Test func aReadUnderWayIsWaitedForNotAskedAgain() async throws {
        let (release, _) = await fixtures.model(isWhatsNewComplete: true, encryption: .exempt)
        release.review = nil
        release.reviewReadAt = nil
        let before = fixtures.release.reviewReads
        let (end, arrives) = AsyncStream.makeStream(of: Void.self)
        fixtures.release.reviewHold = ([.submissions], end)
        let overview = Task { await release.readReview() }
        try await wait { release.isReadingReview }
        let sheet = SubmitSheetModel(release: release, intent: .version)
        let start = Task { await sheet.start() }
        try await wait { sheet.readSteps.isSuperset(of: [.version, .questions, .events, .submissions]) }
        arrives.finish()
        await overview.value
        await start.value
        #expect(!sheet.isReading)
        #expect(fixtures.release.reviewReads == before + 1)
    }

    @Test func everyPartOfTheReviewHasItsRow() {
        #expect(SubmitReadingStep.ofReview == [.submissions, .purchases, .pages, .extras])
        #expect(Set(SubmitReadingStep.allCases.map(\.title)).count == SubmitReadingStep.allCases.count)
    }

    // MARK: - Questions

    @Test func theQuestionsComeOneAtATimeThenTheList() async {
        let sheet = await sheet(isWhatsNewComplete: false, encryption: nil)
        #expect(sheet.questions == [.whatsNew(.italian), .encryption])
        #expect(sheet.page == .question(0))
        #expect(sheet.place == "1 of 2")
        // Italian has nothing written: it's written here.
        #expect(!sheet.canContinue)
        sheet.writtenTexts[.italian] = "  "
        #expect(!sheet.canContinue)
        sheet.writtenTexts[.italian] = "Nuovo Calendario dell’umore."
        #expect(sheet.canContinue)
    }

    @Test func theEncryptionAnswerIsKeptForTheBuild() async {
        let sheet = await sheet(encryption: nil)
        #expect(sheet.questions == [.encryption])
        #expect(sheet.place == nil)
        #expect(!sheet.canContinue)
        sheet.encryption = .exempt
        await sheet.continueQuestions()
        #expect(sheet.page == .list)
        #expect(sheet.release.options.encryption == .exempt)
        #expect(sheet.release.submitFacts.isVersionGoing)
    }

    @Test func leavingTheFirstQuestionClosesOrGoesBackToTheList() async {
        let first = await sheet(encryption: nil)
        await first.leave()
        #expect(first.exit == .close)

        let finish = await sheet(.list, encryption: nil)
        await finish.perform(.finishVersion)
        #expect(finish.page == .question(0))
        await finish.leave()
        #expect(finish.page == .list)
        #expect(finish.exit == nil)
    }

    // MARK: - Build and release

    @Test func anotherBuildCountsOnlyWithItsButton() async {
        let sheet = await sheet()
        await sheet.perform(.changeBuild)
        #expect(sheet.page == .build)
        #expect(sheet.buildID == "build-212")
        sheet.buildID = "build-211"
        await sheet.leave()
        #expect(sheet.page == .list)
        #expect(sheet.release.options.buildID == "build-212")

        await sheet.perform(.changeBuild)
        sheet.buildID = "build-211"
        sheet.useBuild()
        #expect(sheet.page == .list)
        #expect(sheet.release.options.buildID == "build-211")
    }

    @Test func theReleaseCountsOnlyWithItsButton() async {
        let sheet = await sheet()
        await sheet.perform(.changeRelease)
        sheet.releaseOptions.timing = .afterApproval
        await sheet.leave()
        #expect(sheet.release.options.timing == .manual)
        await sheet.perform(.changeRelease)
        sheet.releaseOptions.timing = .afterApproval
        sheet.useRelease()
        #expect(sheet.page == .list)
        #expect(sheet.release.options.timing == .afterApproval)
    }

    // MARK: - Buttons

    @Test func aFixGoesWhereItsMade() async {
        let sheet = await sheet()
        await sheet.perform(.fix(.submitSheet))
        #expect(sheet.page == .release, "The release date is fixed here")
        await sheet.leave()
        let place = SubmissionBlocker.Destination.section(.inAppEvents, .showInAppEvents(eventID: "mood"))
        await sheet.perform(.fix(place))
        #expect(sheet.exit == .place(place))
    }

    @Test func readingWhatWaitsGoesToReviewAndPush() async {
        let sheet = await sheet()
        await sheet.perform(.readChanges)
        #expect(sheet.exit == .changes)
    }

    @Test func submitClosesTheSheetOnlyWhenItWent() async {
        let sheet = await sheet()
        fixtures.release.refuses = true
        await sheet.perform(.submit)
        #expect(sheet.exit == nil)
        #expect(sheet.release.submitError != nil)
        fixtures.release.refuses = false
        await sheet.perform(.submit)
        #expect(sheet.exit == .close)
        #expect(fixtures.release.plans.count == 1)
    }

    @Test func takeItOutAsksFirst() async {
        let rejected = SampleReviewSnapshots.together(state: "UNRESOLVED_ISSUES", mood: .rejected, others: .accepted)
        fixtures.release.reviewSnapshot = SampleReviewSnapshots.snapshot(submissions: [rejected])
        let sheet = await sheet(.inside(rejected.id), .accepted)
        await sheet.perform(.askTakeOut(rejected.id, SampleReviewSnapshots.moodItemID))
        #expect(sheet.page == .takeOut(rejected.id, SampleReviewSnapshots.moodItemID))
        #expect(fixtures.release.actions.isEmpty)
        await sheet.leave()
        #expect(sheet.page == .inside(rejected.id))
        await sheet.perform(.takeOut(rejected.id, SampleReviewSnapshots.moodItemID))
        #expect(fixtures.release.actions == ["takeOut \(SampleReviewSnapshots.moodItemID)"])
        #expect(sheet.exit == .close)
    }
}
#endif
