//
//  ReleaseViewModelSubmitTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// What Submit sends for Lumen Journal 1.4: one review with everything
/// that's checked, what stays behind, and what a refusal leaves.
@MainActor
@Suite("ReleaseViewModel · Submit")
struct ReleaseViewModelSubmitTests {
    typealias Data = SampleReleaseData

    private let fixtures = ReleaseModelFixtures()
    private var release: FakeReleaseServices { fixtures.release }
    private var app: StoreApp { fixtures.app }
    private var events: InAppEventsStore { fixtures.events }
    private var claims: ProjectLinkClaimsCenter { fixtures.claims }

    private func makeModel(
        _ phase: SampleReleasePhase = .prepare, isWhatsNewComplete: Bool = false, encryption: EncryptionAnswer? = nil,
        suggestions: FieldSuggestionStore = FieldSuggestionStore(), inAppEvents: [InAppEvent]? = nil
    ) async -> (model: ReleaseViewModel, services: WorkspaceServices) {
        await fixtures.model(
            phase, isWhatsNewComplete: isWhatsNewComplete, encryption: encryption, suggestions: suggestions, inAppEvents: inAppEvents
        )
    }

    @Test func submittingSendsOneReviewAndKeepsTheEncryptionAnswer() async throws {
        release.reviewSnapshot = SampleReviewSnapshots.snapshot()
        let (model, services) = await makeModel(isWhatsNewComplete: true)
        model.options.encryption = .exempt
        var messages: [String] = []
        model.onMessage = { messages.append($0) }
        #expect(model.submitFacts.goingCount == 5)
        #expect(await model.submit())

        let plan = try #require(release.plans.first)
        #expect(release.plans.count == 1)
        #expect(plan.appID == app.id)
        #expect(plan.version?.id == Data.versionID)
        #expect(plan.version?.buildID == "build-212")
        #expect(plan.version?.attachedBuildID == "build-212")
        // The build has no answer yet: this one is written on it.
        #expect(plan.version?.usesNonExemptEncryption == false)
        #expect(plan.version?.timing == .manual)
        #expect(plan.version?.isPhased == true)
        #expect(Set(plan.parts) == [
            SampleReviewSnapshots.familyPart, SampleReviewSnapshots.monthlyPart, SampleReviewSnapshots.diaryPart, SampleReviewSnapshots.moodPart,
        ])
        #expect(messages == ["Sent 5 things to Apple."])
        #expect(services.appInformation.notes.notes(for: app.id).exportAnswers == EncryptionAnswer.exempt.answers)
        #expect(model.submitError == nil)
    }

    @Test func whatIsUncheckedStaysBehind() async throws {
        let (model, _) = await makeModel(isWhatsNewComplete: true, encryption: .exempt)
        let mood = ReviewItem.id(.event, SampleInAppEventsData.moodID)
        model.toggleItem(mood)
        model.options.isPhased = false
        model.options.timing = .afterApproval
        var messages: [String] = []
        model.onMessage = { messages.append($0) }
        #expect(await model.submit())
        let plan = try #require(release.plans.first)
        #expect(plan.parts.isEmpty)
        // Seen and left out: it leaves a draft it's in.
        #expect(plan.leavesOut(SampleReviewSnapshots.moodPart))
        #expect(plan.version?.isPhased == false)
        #expect(plan.version?.timing == .afterApproval)
        #expect(messages == ["Sent 1.4 to Apple."])
    }

    /// Everything ready can go without the version, too.
    @Test func withoutTheVersionTheRestGoesAlone() async throws {
        release.reviewSnapshot = SampleReviewSnapshots.snapshot()
        let (model, _) = await makeModel()
        #expect(model.submitFacts.place == .withoutVersion)
        #expect(await model.submit())
        let plan = try #require(release.plans.first)
        #expect(plan.version == nil)
        #expect(plan.parts.count == 4)
    }

    /// With 1.4 out for everyone, the sheet and the Overview count the same
    /// things: the events are read then too.
    @Test func eventsAreReadWithNoVersionToSubmit() async {
        release.reviewSnapshot = SampleReviewSnapshots.snapshot(liveVersion: "1.4")
        let (model, _) = await makeModel(.live, isWhatsNewComplete: true, encryption: .exempt)
        #expect(model.submitFacts.version == nil)
        #expect(model.submitFacts.readyWithoutVersion.contains { $0.kind == .event })
        #expect(model.submitFacts.readyWithoutVersion.count == model.submitFacts.goingCount)
    }

    /// The Store Page's changes are the version's: they stay in Review &
    /// Push while it does.
    @Test func theVersionsChangesStayWithIt() async {
        release.reviewSnapshot = SampleReviewSnapshots.snapshot()
        fixtures.queue.upsert(ReleaseDebugScenes.acceptedWhatsNew)
        let (model, _) = await makeModel(isWhatsNewComplete: true, encryption: .exempt)
        #expect(model.submitFacts.sentFirst?.count == 1)
        model.toggleItem(ReviewItem.id(.version, Data.versionID))
        #expect(model.submitFacts.sentFirst == nil)
        #expect(await model.submit())
        #expect(release.plans.first?.version == nil)
        #expect(model.pendingCount == 1)
    }

    /// Alba 1.2.0: an event without a deep link made App Store Connect
    /// refuse the whole submission. Now it waits on top, unchecked, and the
    /// rest goes.
    @Test func anEventAppReviewWouldRefuseStaysBehind() async throws {
        var mood = SampleInAppEventsData.mood
        mood.deepLink = nil
        let (model, _) = await makeModel(isWhatsNewComplete: true, encryption: .exempt, inAppEvents: [mood])
        let item = try #require(model.reviewItems.first)
        #expect(item.name == "Mood Calendar")
        #expect(item.problem?.text == "No deep link: Open on the card has nowhere to go.")
        #expect(item.problem?.destination == .section(.inAppEvents, .showInAppEvents(eventID: mood.id)))
        #expect(!model.submitFacts.isGoing(item))
        #expect(await model.submit())
        #expect(release.plans.first?.parts.isEmpty == true)
    }

    /// Lumen's project doesn't declare lumen://: it can't go. Once it does
    /// and the link was checked in build 212, picking 211 warns on its row.
    @Test func theDeepLinkCheckWarnsAboutAnOlderBuild() async throws {
        let (model, _) = await makeModel(isWhatsNewComplete: true, encryption: .exempt)
        let mood = try #require(model.events.first { $0.id == SampleInAppEventsData.moodID })
        func row() -> ReviewItem? { model.reviewItems.first { $0.ownerID == mood.id } }
        claims.pin(.read(folder: "/Lumen", claims: ProjectLinkClaims(targets: ["Lumen"])), for: app.id)
        #expect(row()?.problem?.text == "Lumen Journal doesn’t open lumen:// links yet")

        claims.pin(.read(folder: "/Lumen", claims: ProjectLinkClaims(schemes: ["lumen"], targets: ["Lumen"])), for: app.id)
        #expect(row()?.problem == nil)
        events.setDeepLinkReport(InAppEventDeepLinkReport(
            eventID: mood.id, deepLink: SampleInAppEventsData.moodDeepLink, opens: true, shows: "The Mood Calendar", beforeStart: "Starts Nov 24",
            needsPremium: false, location: "Lumen/LumenApp.swift:48", build: "1.4 (212)", testedInSimulator: true, problems: [],
            client: "Claude Code", date: Data.today
        ), for: app.id)
        model.options.buildID = "build-211"
        #expect(row()?.caution == "Build 211 is older than the build where Lumen Journal opens these links (212).")
        #expect(row().map(model.submitFacts.isGoing) == true)
        model.options.buildID = "build-212"
        #expect(row()?.caution == nil)
    }

    /// What App Store Connect refused is named, goes on top unchecked, and
    /// can be checked to try it again.
    @Test func aRefusedItemMovesOnTopAndTheRestStaysChecked() async {
        release.reviewSnapshot = SampleReviewSnapshots.snapshot()
        let (model, _) = await makeModel(isWhatsNewComplete: true, encryption: .exempt)
        release.failure = SubmissionFailure(
            step: .add(SampleReviewSnapshots.diaryPart), message: "No.",
            underlying: .rejected(statusCode: 409, code: "STATE_ERROR", detail: "The page has no screenshot.")
        )
        #expect(await !model.submit())
        #expect(model.submitError?.summary == "App Store Connect didn’t take Private diary. Nothing went to App Review.")
        let diary = ReviewItem.id(.productPage, SampleReviewSnapshots.diary.id)
        #expect(Set(model.refusals.keys) == [diary])
        #expect(model.submitFacts.goingCount == 4)
        #expect(SubmitListBuilder(facts: model.submitFacts).content.groups.first?.rows.first?.title == "Private diary")

        release.failure = nil
        model.toggleItem(diary)
        #expect(model.submitFacts.goingCount == 5)
        #expect(await model.submit())
        #expect(release.plans.last?.parts.contains(SampleReviewSnapshots.diaryPart) == true)
    }

    @Test func aRefusedSubmissionSaysWhyAndChangesNothing() async {
        let (model, services) = await makeModel(isWhatsNewComplete: true)
        model.options.encryption = .noEncryption
        release.refuses = true
        #expect(await !model.submit())
        #expect(model.submitError?.summary.hasPrefix("Nothing was submitted.") == true)
        #expect(!model.isSubmitting)
        #expect(services.appInformation.notes.notes(for: app.id).exportAnswers == nil)
    }

    /// SimProps: the first Submit made the phased release and stopped; the
    /// second was refused because the sheet still said there was none.
    /// Now the sheet reads the version again and keeps the person's answers.
    @Test func aSubmissionThatStoppedHalfwayReadsTheVersionAgain() async {
        let (model, _) = await makeModel(isWhatsNewComplete: true)
        model.options.encryption = .noEncryption
        model.options.timing = .afterApproval
        release.refuses = true
        var halfway = Data.status(.prepare)
        halfway.phased = PhasedRelease(id: "ph-made", state: .inactive, day: 0, startDate: nil)
        release.status = halfway

        #expect(await !model.submit())
        #expect(model.submitError != nil)
        #expect(model.status?.phased?.id == "ph-made")
        #expect(model.options.timing == .afterApproval)
        #expect(model.options.encryption == .noEncryption)
    }

    // MARK: - What waits for the answer elsewhere

    /// A page sent from here is followed from now, and an assistant's
    /// "submit it" is done; taken back, neither waits.
    @Test func whatWentIsFollowedAndItsSuggestionsAreDone() async {
        release.reviewSnapshot = SampleReviewSnapshots.snapshot()
        fixtures.pageSuggestions.suggest(ProductPageReviewSuggestion(
            appID: app.id, pageID: SampleReviewSnapshots.diary.id, action: .submit, why: "Ready since Monday.", client: "Claude Code"
        ))
        fixtures.eventSuggestions.suggest(InAppEventSubmitSuggestion(
            appID: app.id, eventID: SampleInAppEventsData.moodID, why: "It starts in 8 days.", client: "Claude Code"
        ))
        let (model, _) = await makeModel(isWhatsNewComplete: true, encryption: .exempt)
        #expect(await model.submit())
        #expect(fixtures.pages.archive(for: app.id).reviewStates?[SampleReviewSnapshots.diaryPart.resourceID] == .waitingForReview)
        #expect(fixtures.pageSuggestions.suggestion(for: app.id, pageID: SampleReviewSnapshots.diary.id) == nil)
        #expect(fixtures.eventSuggestions.suggestion(for: app.id, eventID: SampleInAppEventsData.moodID) == nil)

        release.status = Data.status(.waiting)
        release.reviewSnapshot = SampleReviewSnapshots.snapshot(submissions: [SampleReviewSnapshots.together(state: "WAITING_FOR_REVIEW")])
        await model.load()
        await model.readReview(force: true)
        model.askCancel(SampleReviewSnapshots.withVersionID)
        await model.perform(.cancelSubmission)
        #expect(release.actions == ["cancel \(SampleReviewSnapshots.withVersionID)"])
        #expect(!fixtures.pages.followsReview(for: app.id))
    }
}
#endif
