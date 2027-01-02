//
//  ReleaseViewModelTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Submit for Review and release, over the sample account's Lumen Journal
/// 1.4: what the card and the sheet say is missing, and each button after
/// submitting. (What Submit sends: `ReleaseViewModelSubmitTests`.)
@MainActor
@Suite("ReleaseViewModel")
struct ReleaseViewModelTests {
    typealias Data = SampleReleaseData

    private let fixtures = ReleaseModelFixtures()
    private var release: FakeReleaseServices { fixtures.release }
    private var app: StoreApp { fixtures.app }
    private var queue: ChangeQueue { fixtures.queue }
    private var store: ReleaseStore { fixtures.store }

    private func makeModel(
        _ phase: SampleReleasePhase = .prepare, isWhatsNewComplete: Bool = false, encryption: EncryptionAnswer? = nil,
        suggestions: FieldSuggestionStore = FieldSuggestionStore(), inAppEvents: [InAppEvent]? = nil
    ) async -> (model: ReleaseViewModel, services: WorkspaceServices) {
        await fixtures.model(
            phase, isWhatsNewComplete: isWhatsNewComplete, encryption: encryption, suggestions: suggestions, inAppEvents: inAppEvents
        )
    }

    /// The Overview's version card over the model, with nothing kept from
    /// other runs.
    private func card(_ model: ReleaseViewModel) -> OverviewVersionContent? {
        OverviewVersionFacts(
            release: model, content: nil, report: nil, fixed: [], isPutOff: { _ in false }, drafts: OverviewQuestionDraftStore(),
            rejections: RejectionStore(), appChanges: ChangeAppStore(), client: "Claude Code"
        ).map { OverviewVersionBuilder(facts: $0).content() }
    }

    // MARK: - Before submitting

    @Test func theCardNamesWhatStopsTheSubmission() async throws {
        let (model, _) = await makeModel(suggestions: Data.suggestions())
        #expect(model.phase == .prepare)
        // Build 212 has no encryption answer, and Italian no What's New.
        #expect(model.submissionBlockers.map(\.id).starts(with: ["whatsNew", "encryption"]))
        let card = try #require(card(model))
        #expect(card.title.contains("1.4"))
        #expect(card.steps.first?.state == .current)
        #expect(card.groups.first?.id == "needs")
        #expect(card.groups.first?.rows.map(\.id).contains("encryption") == true)
        #expect(card.buttons.count(where: \.isPrimary) == 1)
        #expect(model.summary?.accessibilityText == "Version 1.4, Not submitted yet")
    }

    @Test func withNothingMissingTheCardOffersToSubmit() async throws {
        let (model, _) = await makeModel(isWhatsNewComplete: true, encryption: .exempt)
        #expect(model.submissionBlockers.allSatisfy { !$0.stopsSubmit })
        let card = try #require(card(model))
        #expect(card.title == "1.4 is ready to submit")
        #expect(card.buttons.map(\.action) == [.submit(.version)])
    }

    /// What's New and encryption are asked before the list; the version
    /// can't go until both are answered.
    @Test func theQuestionsComeBeforeTheList() async {
        let (model, _) = await makeModel(inAppEvents: [])
        #expect(model.submitQuestions == [.whatsNew(.italian), .encryption])
        #expect(model.versionProblem?.text == "What’s New is missing in Italian.")
        #expect(!model.canSubmit)
        #expect(!model.submitFacts.isVersionGoing)
        #expect(await !model.submit())
        #expect(release.plans.isEmpty)
        // The newest build that's ready is chosen: 213 is still processing.
        #expect(model.selectedBuild?.number == "212")
    }

    @Test func anAcceptedWhatsNewCountsBecauseItsSentFirst() async {
        queue.upsert(ReleaseDebugScenes.acceptedWhatsNew)
        let (model, _) = await makeModel(encryption: .exempt)
        #expect(model.whatsNewRows.first { $0.locale == .italian }?.state == .notPushed)
        #expect(model.versionProblem == nil)
        #expect(model.submitFacts.sentFirst?.sections == ["Store Page"])
    }

    @Test func aReleaseDateHasToBeAhead() async {
        let (model, _) = await makeModel(isWhatsNewComplete: true, encryption: .exempt)
        #expect(model.canSubmit)
        model.options.timing = .scheduled
        model.options.releaseDate = Data.today.addingTimeInterval(-3600)
        #expect(model.versionProblem?.text == "Its release date has passed.")
        #expect(model.versionProblem?.destination == .submitSheet)
        model.options.releaseDate = Data.today.addingTimeInterval(3 * 86400)
        #expect(model.canSubmit)
    }

    @Test func withoutAProcessedBuildThereIsNothingToSubmit() async {
        let (model, _) = await makeModel(isWhatsNewComplete: true, encryption: .exempt)
        var status = Data.status(.prepare)
        status.builds = status.builds.filter { $0.processing == .processing }
        model.load(status: status, content: model.content, events: [])
        #expect(model.versionProblem?.text == "It needs a build from Xcode.")
        #expect(card(model)?.title == "Upload a build to start 1.4")
        #expect(card(model)?.buttons.map(\.action) == [.openXcode])
    }

    // MARK: - After submitting

    @Test func cancelingAsksFirstThenTakesTheSubmissionBack() async {
        let (model, _) = await makeModel(.waiting)
        var messages: [String] = []
        model.onMessage = { messages.append($0) }
        // With the Mood Calendar in the same review.
        #expect(card(model)?.title == "1.4 and 1 more are waiting for Apple")
        #expect(card(model)?.buttons.map(\.action) == [.release(.cancelSubmission), .submit(.inside(Data.submissionID))])
        model.request(.cancelSubmission)
        #expect(model.confirming == .cancelSubmission)
        #expect(release.actions.isEmpty)
        release.status = Data.status(.prepare)
        await model.perform(.cancelSubmission)
        #expect(release.actions == ["cancel \(Data.submissionID)"])
        #expect(model.confirming == nil)
        #expect(messages == ["Lumen Journal 1.4 is out of App Review. Edit it, then submit again."])
    }

    /// Apple allows it once App Review has started too.
    @Test func aVersionInReviewCanBeTakenBack() async {
        let (model, _) = await makeModel(.review)
        #expect(model.canCancelSubmission)
        model.request(.cancelSubmission)
        #expect(model.confirming == .cancelSubmission)
        release.status = Data.status(.prepare)
        await model.perform(.cancelSubmission)
        #expect(release.actions == ["cancel \(Data.submissionID)"])
        #expect(model.phase == .prepare)
        #expect(!model.canCancelSubmission)
    }

    /// Everything in the review comes back, what Apple accepted too.
    @Test func theQuestionSaysWhatElseComesOut() async {
        release.reviewSnapshot = SampleReviewSnapshots.snapshot(submissions: [SampleReviewSnapshots.together(state: "IN_REVIEW")])
        let (model, _) = await makeModel(.review)
        #expect(model.consequence(of: .cancelSubmission)
            == "Everything in this review comes back. What Apple already accepted has to be submitted again.")
        var alone = Data.status(.review)
        alone.submission?.items = [ReviewSubmissionItem(id: "i", part: SampleReviewSnapshots.versionPart, state: .readyForReview, name: "1.4")]
        release.status = alone
        await model.load()
        #expect(model.question(of: .cancelSubmission) == "Take 1.4 back from App Review?")
        #expect(model.consequence(of: .cancelSubmission) == "You can edit 1.4 again. Submitting it later starts the review over.")
    }

    @Test func aSubmissionAppleIsStillTakingOutSaysToWait() async {
        let (model, _) = await makeModel(.waiting)
        var messages: [String] = []
        model.onMessage = { messages.append($0) }
        var canceling = Data.status(.waiting)
        canceling.submission?.state = "CANCELING"
        release.status = canceling
        await model.perform(.cancelSubmission)
        #expect(messages == ["Apple is taking Lumen Journal 1.4 out of App Review. Refresh in a few minutes."])
        #expect(card(model)?.title == "Apple is taking 1.4 out of review")
        #expect(card(model)?.buttons.isEmpty == true)
        #expect(!model.canCancelSubmission)
    }

    @Test func anApprovedVersionCantBeTakenBack() async {
        let (model, _) = await makeModel(.pending)
        #expect(!model.canCancelSubmission)
    }

    @Test func anApprovedVersionIsReleasedIntoItsPhasedRelease() async {
        let (model, _) = await makeModel(.pending)
        var messages: [String] = []
        model.onMessage = { messages.append($0) }
        #expect(card(model)?.title == "Apple approved 1.4 and 1 more")
        #expect(model.summary?.action == .release)
        await model.perform(.releaseNow)
        #expect(release.actions == ["release \(Data.versionID)"])
        #expect(messages == ["Releasing 1.4. Phased release: 1% of automatic updates today."])
    }

    /// The window was still reading the version when Release Now was
    /// pressed: what that read brings is from before it.
    @Test(.timeLimit(.minutes(5)))
    func aReadFromBeforeTheWriteIsntTheLastOne() async {
        let (model, _) = await makeModel(.pending)
        let (held, hold) = AsyncStream.makeStream(of: Void.self)
        release.statusHold = held
        let reading = Task { await model.load() }
        while release.statusHold != nil { await Task.yield() }
        release.status = Data.status(.live)
        let releasing = Task { await model.perform(.releaseNow) }
        while release.actions.isEmpty { await Task.yield() }
        for _ in 0..<20 { await Task.yield() }
        hold.finish()
        await reading.value
        await releasing.value
        #expect(model.phase == Data.status(.live).phase)
    }

    /// The Submit sheet opened while the window still read the version:
    /// it waits for that read, and Apple isn't asked twice.
    @Test(.timeLimit(.minutes(5)))
    func whatNeedsTheVersionWaitsForTheReadUnderWay() async {
        let (_, services) = await makeModel()
        let push = PushController(queue: queue, history: PushHistory(), transport: FakePushTransport())
        let model = ReleaseViewModel(
            app: app, services: services, store: store, queue: queue, suggestions: FieldSuggestionStore(), push: push
        )
        let (held, hold) = AsyncStream.makeStream(of: Void.self)
        release.statusHold = held
        let reading = Task { await model.load() }
        while release.statusHold != nil { await Task.yield() }
        // A second read would bring this.
        release.status = Data.status(.live)
        let waiting = Task { await model.loadIfUnread() }
        for _ in 0..<20 { await Task.yield() }
        #expect(model.status == nil)
        hold.finish()
        await waiting.value
        await reading.value
        #expect(model.phase == Data.status(.prepare).phase)
    }

    @Test func aPhasedReleasePausesResumesAndEndsEarly() async {
        let (model, _) = await makeModel(.phased)
        #expect(card(model)?.title == "1.4 is reaching people little by little")
        #expect(card(model)?.sentence == "Day 3 of 7: 5% of automatic updates. Anyone can download it.")
        #expect(card(model)?.buttons.map(\.action) == [.release(.pause), .release(.releaseToEveryone)])
        model.request(.pause)
        #expect(model.confirming == .pause, "pausing asks first")
        #expect(release.actions.isEmpty)
        await model.perform(.pause)
        release.status = Data.status(.paused)
        await model.load()
        #expect(card(model)?.title == "1.4 is paused on day 3")
        #expect(card(model)?.buttons.map(\.action).contains(.release(.resume)) == true)
        await model.perform(.resume)
        model.request(.releaseToEveryone)
        #expect(model.confirming == .releaseToEveryone)
        await model.perform(.releaseToEveryone)
        #expect(release.actions == ["phased \(Data.phasedID) PAUSED", "phased \(Data.phasedID) ACTIVE", "phased \(Data.phasedID) COMPLETE"])
    }

    /// The version goes back in its own review, with the chosen build.
    @Test func aRejectedVersionIsSubmittedAgain() async {
        let submission = SampleReviewSnapshots.together(state: "UNRESOLVED_ISSUES", others: .rejected)
        release.reviewSnapshot = SampleReviewSnapshots.snapshot(submissions: [submission])
        let (model, _) = await makeModel(.rejected)
        #expect(card(model)?.title == "Apple rejected 1.4")
        #expect(await model.submitAgain(submission.id))
        #expect(release.plans.first?.version?.id == Data.versionID)
        #expect(release.plans.first?.version?.buildID == "build-212")
    }

    /// The version was accepted and only the event wasn't: nothing of the
    /// version is written again.
    @Test func aRejectedItemGoesBackMarkedAsFixed() async {
        let submission = SampleReviewSnapshots.together(state: "UNRESOLVED_ISSUES", mood: .rejected, others: .accepted)
        release.reviewSnapshot = SampleReviewSnapshots.snapshot(submissions: [submission])
        let (model, _) = await makeModel(.accepted)
        #expect(await model.submitAgain(submission.id))
        #expect(release.plans.isEmpty)
        #expect(release.actions == ["resubmit \(submission.id) \(SampleReviewSnapshots.moodItemID)"])
    }

    @Test func takingAnItemOutSaysWhereItWent() async {
        let submission = SampleReviewSnapshots.together(state: "UNRESOLVED_ISSUES", mood: .rejected, others: .accepted)
        release.reviewSnapshot = SampleReviewSnapshots.snapshot(submissions: [submission])
        let (model, _) = await makeModel(.accepted)
        var messages: [String] = []
        model.onMessage = { messages.append($0) }
        #expect(await model.takeOut(SampleReviewSnapshots.moodItemID, from: submission.id))
        #expect(release.actions == ["takeOut \(SampleReviewSnapshots.moodItemID)"])
        #expect(messages.first == "Mood Calendar went back to In-App Events.")

        release.refuses = true
        #expect(await !model.takeOut(SampleReviewSnapshots.moodItemID, from: submission.id))
        #expect(model.submitError?.summary.hasPrefix("App Store Connect didn’t take Mood Calendar out.") == true)
    }

    @Test func aWriteAppleRefusesSaysSoAndAnActionWithNothingToActOnDoesNothing() async {
        let (model, _) = await makeModel(.waiting)
        release.refuses = true
        await model.perform(.cancelSubmission)
        #expect(model.actionError != nil)
        #expect(model.busyAction == nil)
        release.refuses = false
        // Nothing is rolling out.
        await model.perform(.pause)
        #expect(model.actionError != nil)
        #expect(release.actions.isEmpty)
    }

    // MARK: - Telling

    @Test func aVersionThatMovedIsAnnouncedOnce() async {
        let (model, _) = await makeModel(.waiting)
        var messages: [String] = []
        model.onMessage = { messages.append($0) }
        release.status = Data.status(.review)
        await model.load()
        await model.load()
        #expect(messages == ["App Review is looking at Lumen Journal 1.4."])
        release.status = Data.status(.pending)
        await model.load()
        #expect(messages.last == "Lumen Journal 1.4 is approved and waiting for you to release it.")
    }

    @Test func everyMoveHasItsSentenceButTheOnesThePersonMade() {
        func said(_ phase: ReleasePhase) -> String? {
            ReleaseViewModel.announcement(phase, version: "1.4", appName: "Lumen")
        }
        #expect(said(.prepare) == nil)
        #expect(said(.waitingForReview) == nil)
        #expect(said(.rejected) == "App Review sent Lumen 1.4 back. Its message is in App Store Connect.")
        #expect(said(.phased(day: 1, isPaused: false)) == "Lumen 1.4 is on the App Store, rolling out over 7 days.")
        #expect(said(.live) == "Lumen 1.4 is on the App Store for everyone.")
        #expect(ReleaseViewModel.sentText(5) == "Sent 5 things to Apple.")
        #expect(ReleaseViewModel.sentText(1) == "Sent 1 thing to Apple.")
        #expect(ReleaseViewModel.sentText(1, version: "1.4") == "Sent 1.4 to Apple.")
    }

    @Test func beforeReadingTheSidebarSaysWhatWasSeenLast() async {
        _ = await makeModel(.phased)
        let services = WorkspaceServices.debug
        let push = PushController(queue: queue, history: PushHistory(), transport: FakePushTransport())
        let fresh = ReleaseViewModel(app: app, services: services, store: store, queue: queue, suggestions: FieldSuggestionStore(), push: push)
        #expect(fresh.status == nil)
        #expect(fresh.summary?.accessibilityText == "Version 1.4, Rolling out · day 3 of 7")
    }
}
#endif
