//
//  FamilyDebugScenesTests.swift
//  AtlasTests
//

#if DEBUG
import Testing
@testable import Atlas

/// The scenes of an app that isn't on iPhone resolve, and their store page
/// says the platform they're about.
@MainActor
@Suite("FamilyDebugScenes")
struct FamilyDebugScenesTests {
    @Test(arguments: FamilyDebugScenes.ids)
    func everySceneHasAView(id: String) {
        #expect(FamilyDebugScenes.view(for: id) != nil)
        #expect(DebugScene.requestedID(in: ["Atlas", "-AtlasDebugScene", id]) == id)
    }

    @Test func idsAreUniqueAndOthersAreLeftAlone() {
        #expect(Set(FamilyDebugScenes.ids).count == FamilyDebugScenes.ids.count)
        #expect(FamilyDebugScenes.ids.count == 13)
        #expect(FamilyDebugScenes.view(for: "sets") == nil)
    }

    @Test(arguments: [AppScreenshotFamily.mac, .vision, .watch])
    func theStorePageSaysTheFamily(family: AppScreenshotFamily) async throws {
        let services = FamilyDebugStorePageServices(family: family, base: SampleStorePageServices())
        let content = try await services.content(for: ScreenshotsTestFixtures.app, versionID: nil)
        var context = ScreenshotsContext(content: content)
        await context.readWatchApp { id in try await services.hasWatchApp(for: ScreenshotsTestFixtures.app, versionID: id) }
        await context.readWatchOnly { id in try await services.isWatchOnly(for: ScreenshotsTestFixtures.app, versionID: id) }
        #expect(context.family == family)
    }
}
#endif
