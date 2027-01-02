//
//  ReviewRiskSampleAppTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The Sample App's window follows its own queue: accepting the Italian
/// What's New takes away the one risk App Review sees there.
@MainActor
@Suite("App Review risks · the Sample App", .sampleStage, .timeLimit(.minutes(2)))
struct ReviewRiskSampleAppTests {
    private static let emptyItalian = "whatsNew:whatsNew.it.empty"

    @Test func acceptingTheItalianTextTakesItsRiskAwayAndUndoBringsItBack() async throws {
        let sample = SampleWorkspace(folder: SampleFolder(root: nil), pushDelay: .zero)
        var services = sample.services
        var storePage = try #require(services.storePage as? SampleStorePageServices)
        // Nothing to read in images here.
        storePage.screenshots = FakeScreenshotsServices()
        services.storePage = storePage
        let center = ReviewRiskCenter()
        center.settle = {}
        let library = AppListViewModel(services: services.appList, selectedAppID: sample.app.id)
        await library.load()
        let follower = ReviewRiskFollower(center: center)
        follower.window = ReviewRiskFollower.Window(
            library: library, navigator: WorkspaceNavigator(), push: sample.push,
            loader: ReviewRiskFactsLoader(
                services: services, changes: sample.changes, versions: sample.versions, apps: { library.apps }, urlProbe: CannedURLProbe()
            )
        )
        let saysItalianIsEmpty = { center.lastReport(for: sample.app.id)?.risks.contains { $0.id == Self.emptyItalian } == true }
        await follower.checkIfOld(sample.app)
        #expect(saysItalianIsEmpty())

        let following = Task { await follower.follow() }
        defer { following.cancel() }
        let content = try await storePage.content(for: sample.app, versionID: nil)
        var listing = content.listing()
        listing.edit(.whatsNew, in: SampleReleaseData.missingLocale, to: SampleReleaseData.suggestedWhatsNew)
        let builder = ListingChangeBuilder(appID: sample.app.id, ids: content.ids, versionString: content.version.versionString)
        let accepted = builder.changes(for: listing)
        sample.changes.upsert(contentsOf: accepted)
        try await ReviewRiskFollowingFixtures.until { !saysItalianIsEmpty() }

        sample.changes.discard(ids: accepted.map(\.id))
        try await ReviewRiskFollowingFixtures.until { saysItalianIsEmpty() }
    }
}
#endif
