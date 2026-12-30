//
//  ReviewPushNextVersionImagesTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// New screenshots while only the App Store's 1.3 is there: "Create version
/// 1.4" waits in Review & Push with them, leaves with them, and goes first.
@MainActor
@Suite("Review & Push · screenshots for a next version")
struct ReviewPushNextVersionImagesTests {
    private let queue = ChangeQueue()
    private let transport = FakePushTransport(responses: NewVersionPushFixtures.created.merging([
        "/v1/appStoreVersionLocalizations": Data(#"{"data":{"type":"appStoreVersionLocalizations","id":"new-loc-nl"}}"#.utf8),
    ]) { first, _ in first })
    private let harness: ScreenshotPushControllerHarness
    private let viewModel: ReviewPushViewModel

    init() async {
        let push = NewVersionPushFixtures.controller(queue, transport)
        push.screenshots.versionPacing = .immediate
        harness = ScreenshotPushControllerHarness(
            context: ScreenshotPushTestFixtures.context(version: ScreenshotsTestFixtures.liveVersion), controller: push.screenshots
        )
        let app = harness.app
        viewModel = ReviewPushViewModel(queue: queue, push: push, selectedAppID: app.id, appName: { _ in app.name })
        await viewModel.loadScreenshotPlans(refreshCount: 0)
    }

    private var creationID: PendingChange.ID { NewAppVersionChangeBuilder(appID: harness.app.id).changeID(platform: "IOS") }

    @Test func theCreationWaitsWithTheImages() throws {
        let plan = try #require(harness.plan)
        #expect(plan.nextVersion == NewAppVersion(versionString: "1.4", platform: "IOS"))
        #expect(plan.blockedReason == nil)
        #expect(queue.changes.map(\.id) == [creationID])
        #expect(queue.changes.first?.title == "Version 1.4")
        #expect(transport.sent.isEmpty)
        #expect(harness.push.transport.log.isEmpty)
    }

    @Test func itLeavesWithTheLastImage() {
        viewModel.discardVisibleImages()
        #expect(queue.changes.isEmpty)
    }

    /// Undo puts the images back in review, and the version they need.
    @Test func undoBringsItBackWithTheImages() async {
        viewModel.discardVisibleImages()
        await harness.controller.undoDiscards(appIDs: [harness.app.id])
        #expect(!viewModel.visibleImages.isEmpty)
        #expect(queue.changes.map(\.id) == [creationID])
    }

    @Test func discardingTheVersionDiscardsItsImages() {
        queue.discard(id: creationID)
        harness.controller.discardImages(waitingFor: [creationID])
        #expect(viewModel.visibleImages.isEmpty)
        #expect(queue.changes.isEmpty)
    }

    /// Only images were chosen: the version goes first, then they go into
    /// its languages.
    @Test func pushingImagesCreatesTheVersionFirst() async {
        harness.push.madeLocalizations["ver9"] = Dictionary(uniqueKeysWithValues: ScreenshotPushTestFixtures.context().localizations.map {
            ($0.key, "new-\($0.value)")
        })
        let images = viewModel.visibleImages
        viewModel.uncheckedImages = Set(images.dropFirst(2).map(\.id))
        viewModel.startPush([], selectedImagesOnly: true)
        await viewModel.push.waitUntilFinished()
        await harness.controller.run?.waitUntilFinished()

        #expect(transport.sent.map(\.path) == [NewVersionPushFixtures.createPath])
        #expect(harness.controller.run?.doneCount == 2)
        let sets = harness.push.transport.log.filter { $0.hasPrefix("create-set") }
        #expect(!sets.isEmpty)
        #expect(sets.allSatisfy { $0.contains(" new-loc-") }, "Not the App Store version's languages")
    }

    // MARK: - A language the App Store's version doesn't have

    /// Dutch's page for 1.4, queued as the Store Page does.
    private func dutchPage() throws -> PendingChange {
        let version = QueuedAppVersion(appID: harness.app.id, version: NewAppVersion(versionString: "1.4", platform: "IOS"))
        let dutch = try #require(StoreLocaleCatalog.locale(code: "nl-NL"))
        let document = StorePageWriteDocument.create(
            type: "appStoreVersionLocalizations", attributes: ["locale": "nl-NL", "description": "Een privédagboek."],
            parent: "appStoreVersion", parentType: "appStoreVersions", parentID: version.versionToken
        )
        return version.tie(PendingChange(
            id: version.listingBuilder.newLocaleChangeID(for: dutch, at: .version), appID: harness.app.id, section: .storePage, group: "Store Page",
            title: "Dutch · Description", oldValue: "", newValue: "Een privédagboek.",
            requests: [PushRequest(method: .post, path: "/v1/appStoreVersionLocalizations", body: document.encoded())]
        ))
    }

    private func imagesWithoutDutch() async throws {
        harness.push.screenshotsContext = ScreenshotPushTestFixtures.context(version: ScreenshotsTestFixtures.liveVersion, missing: ["nl-NL"])
        await viewModel.loadScreenshotPlans(refreshCount: 1)
    }

    @Test func aNewLanguagesImagesJoinWithItsPage() async throws {
        try await imagesWithoutDutch()
        #expect(viewModel.unlocalizedRenders.count == 10)
        #expect(viewModel.unlocalizedGoWithPage)
        #expect(viewModel.pagesForImages.isEmpty)

        let page = try dutchPage()
        queue.upsert(page)
        #expect(viewModel.pagesForImages == [page.id])
        await viewModel.loadScreenshotPlans(refreshCount: 1)
        #expect(viewModel.unlocalizedRenders.isEmpty)
        #expect(harness.plan?.groups.contains { $0.waitsForPage == page.id } == true)

        // A page that can't go takes no images along.
        var blocked = page
        blocked.blockedReason = "Description: 4,100 characters."
        queue.upsert(blocked)
        #expect(viewModel.pagesForImages.isEmpty)
    }

    /// The version, its Dutch page, then the images into it.
    @Test func itsImagesGoAfterItsPage() async throws {
        try await imagesWithoutDutch()
        try queue.upsert(dutchPage())
        await viewModel.loadScreenshotPlans(refreshCount: 1)
        let dutch = try #require(StoreLocaleCatalog.locale(code: "nl-NL"))
        harness.push.madeLocalizations["ver9"] = [dutch: "new-loc-nl"]
        viewModel.uncheckedImages = Set(viewModel.visibleImages.filter { $0.cell.locale != "nl-NL" }.map(\.id))
        viewModel.startPush(queue.changes, selectedImagesOnly: true)
        await viewModel.push.waitUntilFinished()
        await harness.controller.run?.waitUntilFinished()

        #expect(transport.sent.map(\.path) == [NewVersionPushFixtures.createPath, "/v1/appStoreVersionLocalizations"])
        #expect(harness.controller.run?.doneCount == 10)
        #expect(harness.push.transport.log.contains { $0.hasPrefix("create-set") && $0.hasSuffix("new-loc-nl") })
    }

    /// Only its images were picked: the page has texts, so it isn't sent
    /// without being picked, and they say why they wait.
    @Test func itsImagesDontBringThePageAlong() async throws {
        try await imagesWithoutDutch()
        try queue.upsert(dutchPage())
        await viewModel.loadScreenshotPlans(refreshCount: 1)
        viewModel.uncheckedImages = Set(viewModel.visibleImages.filter { $0.cell.locale != "nl-NL" }.map(\.id))
        viewModel.startPush([], selectedImagesOnly: true)
        await viewModel.push.waitUntilFinished()
        await harness.controller.run?.waitUntilFinished()
        #expect(transport.sent.map(\.path) == [NewVersionPushFixtures.createPath])
        #expect(harness.controller.run?.doneCount == 0)
        #expect(harness.controller.run?.failedCount == 0)
        #expect(harness.controller.run?.waitsForVersion == true)
    }
}
#endif
