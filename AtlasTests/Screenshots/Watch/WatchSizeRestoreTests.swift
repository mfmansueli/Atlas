//
//  WatchSizeRestoreTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Restore previous screenshots after Apple Watch screenshots changed size:
/// the kept ones go back in the set of their size, then what Atlas put in
/// the other one leaves it.
@MainActor
@Suite("Apple Watch size change · restore")
struct WatchSizeRestoreTests {
    private typealias Fixtures = WatchSizeChangeFixtures
    private typealias Push = ScreenshotPushTestFixtures

    /// After the size change: two Ultra files, and one put there by someone else.
    private let live = Fixtures.live(Fixtures.liveSet(.ultra, checksums: ["sum-a", "sum-b", "someone-elses"]))

    private func pinned() -> ScreenshotsDocument {
        var document = Fixtures.everythingDeleted()
        document.scope.pin("de-DE", at: ScreenshotsSampleData.liveDate)
        return document
    }

    private func request(images: [ScreenshotBackupImage]) -> ScreenshotRestoreRequest {
        ScreenshotRestoreRequest(locale: "de-DE", backupID: "before", backupDate: ScreenshotsSampleData.liveDate, images: images, watchTypes: [.series7])
    }

    @Test func theKeptSizeGoesBackAndTheOtherLeaves() throws {
        let state = ScreenshotPushState(restores: [request(images: Fixtures.backup().images)])
        let plan = Fixtures.plan(pinned(), live: live, state: state)
        try #require(plan.groups.count == 2)
        let (back, leaving) = (plan.groups[0], plan.groups[1])
        #expect(back.watchType == .series7)
        #expect(back.items.map(\.cell.slot) == [0, 1, 2])
        #expect(back.items.allSatisfy { $0.old == nil })
        #expect(leaving.watchType == .ultra)
        #expect(leaving.items.compactMap(\.old?.id) == ["APP_WATCH_ULTRA-0", "APP_WATCH_ULTRA-1"])
        #expect(leaving.replacement?.groupID == back.id)
        #expect(!plan.items.contains { !$0.isRestore })
    }

    @Test func aRestoreWaitsForWhatHasToLeave() {
        let backup = Fixtures.backup()
        var state = ScreenshotPushState(restores: [request(images: backup.images)])
        let sent = Fixtures.plan(pinned(), live: live, state: state).groups[0].items
        state.settleRestores(done: sent, waiting: ["de-DE"])
        #expect(state.restore(for: "de-DE")?.images.isEmpty == true)

        // The next push only deletes.
        let after = LiveScreenshots(screenshotSets: live.screenshotSets + [Fixtures.liveSet(.series7)])
        let left = Fixtures.plan(pinned(), live: after, state: state)
        #expect(left.groups.map(\.watchType) == [.ultra])
        state.settleRestores(done: left.items, waiting: [])
        #expect(state.restores.isEmpty)
    }

    @Test func pushingItPutsTheSetBackForGood() async throws {
        let harness = ScreenshotPushControllerHarness(document: Fixtures.everythingDeleted())
        harness.screenshots.live = live
        let backup = Fixtures.backup()
        for image in backup.images {
            try harness.push.backupStore.keep(Data("kept \(image.position)".utf8), as: image, appID: harness.app.id, date: backup.date)
        }
        await harness.load()
        #expect(await harness.restore(backup))
        let plan = try #require(harness.plan)
        harness.controller.push([plan], selection: Set(plan.groups.filter(\.isRestore).flatMap(\.items).map(\.id)))
        await harness.controller.run?.waitUntilFinished()

        let log = harness.push.transport.log
        #expect(log.first == "create-set APP_WATCH_SERIES_7 loc-de-DE")
        #expect(log.filter { $0.hasPrefix("delete") } == ["delete APP_WATCH_ULTRA-0", "delete APP_WATCH_ULTRA-1"])
        #expect(Fixtures.uploadsGoFirst(log))
        #expect(harness.push.stateStore.state(appID: harness.app.id).restores.isEmpty)
        // The set changed by hand would send the Ultra files again.
        #expect(harness.screenshots.storedDocument?.handSet(locale: "de-DE", displayType: .watch) == nil)
        #expect(harness.history.records.first?.title == "Screenshots restored · 5 images in 1 locale")
    }

    // MARK: - The backup

    @Test func aBackupFromBeforeReadsAsItWas() throws {
        let json = """
        {"backupID":"b","locale":"de-DE","displayType":"APP_WATCH_ULTRA","position":0,"liveID":"1","fileName":"w.png","origin":"uploadedByHand"}
        """
        let image = try JSONDecoder().decode(ScreenshotBackupImage.self, from: Data(json.utf8))
        #expect(image.id == "b|de-DE|APP_WATCH_ULTRA|0")
        #expect(image.relativePath == "de-DE/APP_WATCH_ULTRA/1.png")
        #expect(image.watchSetType == .ultra)
    }

    @Test func twoSizesInOnePushAreBothKept() {
        var backup = Fixtures.backup(count: 1)
        var ultra = backup.images[0]
        ultra.watchType = .ultra
        backup.add(ultra)
        #expect(backup.images.count == 2)
        #expect(Set(backup.images.map(\.relativePath)).count == 2)
    }
}
#endif
