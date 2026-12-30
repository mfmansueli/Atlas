//
//  StoreVersionDebugScenesTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Board 106's scenes: every id opens a view of its own, and the sample
/// versions reach every stage the pages can show.
@MainActor
@Suite("StoreVersionDebugScenes")
struct StoreVersionDebugScenesTests {
    @Test(arguments: StoreVersionDebugScenes.ids)
    func everySceneHasAView(id: String) {
        #expect(StoreVersionDebugScenes.phases[id] != nil)
        #expect(StoreVersionDebugScenes.view(for: id) != nil)
        #expect(StorePageDebugScenes.view(for: id) == nil)
    }

    @Test func otherIDsAreLeftToTheirSections() {
        #expect(StoreVersionDebugScenes.view(for: "store-editor") == nil)
        #expect(Set(StoreVersionDebugScenes.ids).count == StoreVersionDebugScenes.ids.count)
        #expect(Set(StoreVersionDebugScenes.ids) == Set(StoreVersionDebugScenes.phases.keys))
    }

    @Test(arguments: [
        (SampleReleasePhase.notStarted, StoreVersionStage.notStarted), (.prepare, .writing), (.prepareWithMac, .writing),
        (.waiting, .waitingForApple), (.review, .inReview),
        (.pending, .approvedWaitingForPerson), (.processing, .approvedWaitingForApple), (.accepted, .approvedWaitingForApple),
        (.rejected, .rejected), (.phased, .notStarted), (.first, .writing),
    ])
    func eachPhaseReachesItsStage(phase: SampleReleasePhase, stage: StoreVersionStage) async throws {
        let services = SampleStorePageServices(releaseState: SampleReleaseState(phase))
        let app = StoreApp(id: DebugFixtures.AppID.lumen, name: "Lumen Journal", bundleID: "dev.example.lumen", sku: nil, primaryLocale: "en-US")
        let model = StorePageViewModel(app: app, services: services, queue: ChangeQueue())
        await model.load()
        let context = try #require(model.context)
        #expect(context.stage == stage)
        #expect(context.isFirstVersion == (phase == .first))
        #expect(model.tab == context.openingTab)
    }

    /// The three pages of a scene read one state: taking 1.4 back on the
    /// release card opens it on the Store Page and App Information too.
    @Test func aScenesPagesFollowOneVersion() async throws {
        let state = SampleReleaseState(.review)
        var services = WorkspaceServices.debug
        services.storePage = SampleStorePageServices(releaseState: state)
        services.release = SampleReleaseServices(state: state)
        services = services.followingOneVersion()
        let app = StoreApp(id: DebugFixtures.AppID.lumen, name: "Lumen Journal", bundleID: "dev.example.lumen", sku: nil, primaryLocale: "en-US")
        #expect(try await services.appInformation.content(for: app, versionID: nil).version?.state == .inReview)
        try await services.release.cancelSubmission("sub-1")
        #expect(try await services.appInformation.content(for: app, versionID: nil).version?.state == .prepareForSubmission)
        #expect(try await services.storePage.content(for: app, versionID: nil).version.state == .prepareForSubmission)
    }
}
#endif
