//
//  SubmitDebugScenesTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Board 107's scenes: each exists, and what it sets up is the state it's
/// named after.
@MainActor
@Suite("DEBUG scenes · Submit")
struct SubmitDebugScenesTests {
    private func model(_ id: String) async -> ReleaseViewModel {
        let queue = ChangeQueue()
        let state = SubmitDebugStage.state(for: id)
        var services = ReleaseDebugScenes.services(state.phase, encryption: .exempt)
        services.release = SampleReleaseServices(state: state)
        services.inAppEvents = SampleInAppEventsServices(events: [SampleInAppEventsData.mood])
        let push = PushController(queue: queue, history: PushHistory(), transport: FakePushTransport())
        let model = ReleaseViewModel(
            app: DebugFixtures.lumen, services: services, store: SampleReleaseData.store(state.phase), queue: queue, suggestions: FieldSuggestionStore(),
            push: push, events: InAppEventsStore()
        )
        model.now = { SampleReleaseData.today }
        model.linkClaims = ProjectLinkClaimsCenter()
        await model.load()
        await model.readReview(force: true)
        return model
    }

    @Test func everySceneIsThereAndOthersAreLeft() {
        defer { ReleaseDebugLaunch.pending = nil }
        for id in SubmitDebugScenes.ids {
            #expect(SubmitDebugScenes.view(for: id) != nil, "\(id)")
        }
        #expect(SubmitDebugScenes.view(for: "su-unknown") == nil)
        #expect(SubmitDebugScenes.view(for: "overview") == nil)
    }

    @Test func aSheetOpensOnItsPage() {
        #expect(SubmitDebugStage.launch(for: "su-ready").opens == .version)
        #expect(SubmitDebugStage.launch(for: "su-nover").opens == .list)
        #expect(SubmitDebugStage.launch(for: "su-in").opens == .inside(SampleReviewSnapshots.withVersionID))
        #expect(SubmitDebugStage.launch(for: "su-ov").opens == nil)
        #expect(SubmitDebugStage.launch(for: "su-enc").encryption == nil)
        #expect(SubmitDebugStage.launch(for: "su-bld").sheetActions == [.changeBuild])
    }

    @Test func bothPlacesAreTakenInFull() async {
        let facts = await model("su-full").submitFacts
        #expect(facts.withVersion != nil)
        #expect(facts.withoutVersion != nil)
        #expect(facts.place == .none)
        #expect(facts.items.map(\.name) == ["Winter reading"])
    }

    @Test func aRejectedEventHoldsTheVersion() async throws {
        let facts = await model("su-reject").submitFacts
        let submission = try #require(facts.withVersion)
        #expect(submission.hasUnresolvedIssues)
        #expect(submission.rejectedItems.map(\.part) == [SampleReviewSnapshots.moodPart])
    }

    @Test func aPurchaseWithoutItsPictureWaits() async {
        let facts = await model("su-problem").submitFacts
        #expect(facts.items.filter { facts.problem(of: $0) != nil }.map(\.name) == ["Lumen Plus Family"])
    }
}
#endif
