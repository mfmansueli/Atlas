//
//  DevicePreviewDebugScenesTests.swift
//  AtlasTests
//

#if DEBUG
import Testing
@testable import Atlas

/// Board 116's scenes: each resolves, and the page it opens has the state
/// it's named after.
@MainActor
@Suite("DevicePreviewDebugScenes", .serialized)
struct DevicePreviewDebugScenesTests {
    private func model(_ id: String) async -> ScreenshotsViewModel {
        let services = DevicePreviewDebugScenes.screenshots(for: id)
        let context = FamilyTestFixtures.context(DevicePreviewDebugScenes.family(of: id))
        let model = ScreenshotsViewModel(app: ScreenshotsTestFixtures.app, services: services, context: context)
        model.storeContent = SampleStorePageContent.lumen(versionID: nil)
        await model.load()
        await services.opening?.run(on: model)
        model.renderQueue.cancel()
        return model
    }

    private func preview(_ id: String) async throws -> DevicePreview {
        let model = await model(id)
        let platform = try #require(model.devicePagePlatform)
        return model.devicePreview(platform, locale: .englishUS, changes: DevicePreviewDebugScenes.pendingChanges(for: id))
    }

    @Test(arguments: DevicePreviewDebugScenes.ids)
    func everySceneHasAView(id: String) {
        defer {
            ScreenshotsPreviewSheet.debugSide = .after
            ScreenshotsPreviewSheet.debugIsLarger = false
        }
        #expect(DevicePreviewDebugScenes.view(for: id) != nil)
        #expect(DebugScene.requestedID(in: ["Atlas", "-AtlasDebugScene", id]) == id)
        #expect(ScreenshotsPreviewSheet.debugSide == (["wv-waitn", "wv-macn"].contains(id) ? .now : .after))
        #expect(ScreenshotsPreviewSheet.debugIsLarger == (id == "wv-big"))
    }

    @Test(arguments: [("wv-shots", 4), ("wv-mac", 5), ("wv-vis", 3)])
    func everyScreenshotIsLive(id: String, count: Int) async throws {
        let preview = try await preview(id)
        #expect(preview.after.shots.count == count)
        #expect(!preview.hasChanges)
    }

    @Test func twoScreenshotsAndTheSubtitleWaitOnTheWatch() async throws {
        let preview = try await preview("wv-wait")
        #expect(preview.changes.count == 3)
        #expect(preview.changes.afterNote == "Outlined: 2 new screenshots. The subtitle is new too.")
        #expect(preview.now.shots.count == preview.after.shots.count)
    }

    @Test func aCaptionWaitsOnTheMac() async throws {
        let preview = try await preview("wv-macw")
        #expect(preview.changes.count == 1)
        #expect(preview.changes.captionShot == 2)
    }

    @Test func thePageBehindHasThePreviewClosed() async {
        #expect(await !model("wv-page0").viewState.isPreviewPresented)
        #expect(await model("wv-none").viewState.isPreviewPresented)
    }

    @Test func othersAreLeftAlone() {
        #expect(DevicePreviewDebugScenes.view(for: "shots-watch-only") == nil)
        #expect(Set(DevicePreviewDebugScenes.ids).count == 11)
    }
}
#endif
