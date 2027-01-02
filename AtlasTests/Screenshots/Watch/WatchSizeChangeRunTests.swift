//
//  WatchSizeChangeRunTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Pushing Apple Watch screenshots of another size: the old set loses its
/// screenshots only once the new ones are in App Store Connect, so the
/// language always has some.
@MainActor
@Suite("Apple Watch size change · push")
struct WatchSizeChangeRunTests {
    private typealias Fixtures = WatchSizeChangeFixtures
    private typealias Push = ScreenshotPushTestFixtures

    private let plan = Fixtures.plan(Fixtures.everythingDeleted(), live: Fixtures.live(Fixtures.liveSet(.series7)))

    private func deletes(_ run: ScreenshotPushRun) -> [ScreenshotUploadItem] {
        run.items.filter { $0.plan.content == .delete }
    }

    private static let notReplaced = ScreenshotUploadStatus.notSent("Not deleted: an image in this set didn’t go.")
    private static let processing = ScreenshotUploadStatus
        .notSent("Not deleted yet: Apple is still processing the new images. Push again in a few minutes.")

    @Test func theOldSetsScreenshotsGoAfterTheNewOnes() async {
        let transport = FakeScreenshotUploadTransport()
        let backups = InMemoryScreenshotBackupStore()
        let run = await Push.push([plan], environment: Push.environment(transport, backups: backups, concurrentSets: 6))
        #expect(run.doneCount == 5)
        #expect(transport.log.first == "create-set APP_WATCH_ULTRA loc-de-DE")
        #expect(transport.log.filter { $0.hasPrefix("delete") } == (0..<3).map { "delete APP_WATCH_SERIES_7-\($0)" })
        #expect(Fixtures.uploadsGoFirst(transport.log))
        #expect(!transport.log.contains { $0.hasPrefix("reorder set-APP_WATCH_SERIES_7") })

        let kept = backups.backup(id: run.backupID, appID: Push.app.id)?.images ?? []
        #expect(kept.map(\.liveID) == ["APP_WATCH_SERIES_7-0", "APP_WATCH_SERIES_7-1", "APP_WATCH_SERIES_7-2"])
        #expect(kept.allSatisfy { $0.watchType == .series7 })
        #expect(kept.first?.relativePath == "de-DE/APP_WATCH_SERIES_7/1.png")
    }

    @Test func aFailedUploadDeletesNothingUntilItsRetry() async {
        let transport = FakeScreenshotUploadTransport(.init(timeouts: ["b": 1]))
        let run = await Push.push([plan], environment: Push.environment(transport))
        #expect(run.failedCount == 1)
        #expect(deletes(run).allSatisfy { $0.status == Self.notReplaced })
        #expect(!transport.log.contains { $0.hasPrefix("delete APP_WATCH_SERIES_7") })

        run.retryFailed()
        await run.waitUntilFinished()
        #expect(run.doneCount == 5)
        #expect(transport.log.count { $0.hasPrefix("delete APP_WATCH_SERIES_7") } == 3)
    }

    @Test func anImageAppleCantProcessDeletesNothing() async {
        let transport = FakeScreenshotUploadTransport(.init(processingFailures: ["a"]))
        let run = await Push.push([plan], environment: Push.environment(transport))
        #expect(deletes(run).allSatisfy { $0.status == Self.notReplaced })
        #expect(!transport.log.contains { $0.hasPrefix("delete APP_WATCH_SERIES_7") })
    }

    @Test func imagesStillProcessingDeleteNothing() async {
        let transport = FakeScreenshotUploadTransport(.init(processingChecks: ["a": 1000]))
        let run = await Push.push([plan], environment: Push.environment(transport))
        #expect(deletes(run).allSatisfy { $0.status == Self.processing })
        #expect(!transport.log.contains { $0.hasPrefix("delete") })
    }

    @Test func deletesChosenWithoutTheUploadsWait() async {
        let transport = FakeScreenshotUploadTransport()
        let ids = Set(plan.groups[1].items.map(\.id))
        let run = await Push.push([plan], selection: ids, environment: Push.environment(transport))
        #expect(run.items.count == 3)
        #expect(run.items.allSatisfy { $0.status == Self.notReplaced })
        #expect(transport.log.isEmpty)
    }

    /// The next push, once Apple finished: only the deletes are left.
    @Test func theNextPushDeletesWhatWaited() async {
        var ultra = Fixtures.liveSet(.ultra, checksums: ["sum-a", "sum-b"])
        ultra.screenshots[0].deliveryState = ScreenshotDeliveryState(state: "UPLOAD_COMPLETE")
        let left = Fixtures.plan(Fixtures.everythingDeleted(), live: Fixtures.live(ultra, Fixtures.liveSet(.series7)))
        #expect(left.groups.map(\.watchType) == [.series7])
        let transport = FakeScreenshotUploadTransport()
        let run = await Push.push([left], environment: Push.environment(transport))
        #expect(run.doneCount == 3)
        #expect(transport.log.first == "status APP_WATCH_ULTRA-0")
    }
}
#endif
