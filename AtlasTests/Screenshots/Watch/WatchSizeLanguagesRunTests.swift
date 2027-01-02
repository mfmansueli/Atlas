//
//  WatchSizeLanguagesRunTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// "The old one comes off only when every new screenshot has arrived. If one
/// fails, the old set stays.": the size is one for the app, so that's every
/// language's, also when the connection drops.
@MainActor
@Suite("Apple Watch size change · every language")
struct WatchSizeLanguagesRunTests {
    private typealias Fixtures = WatchSizeLanguagesFixtures
    private typealias Push = ScreenshotPushTestFixtures

    private let plan = Fixtures.plan(Fixtures.changed(), live: Fixtures.oldLive)

    private func deletes(_ run: ScreenshotPushRun, in locale: String) -> [ScreenshotUploadStatus] {
        run.items.filter { $0.plan.content == .delete && $0.plan.cell.locale == locale }.map(\.status)
    }

    @Test(arguments: [1, 6])
    func everyUploadGoesBeforeAnyDelete(concurrentSets: Int) async {
        let transport = FakeScreenshotUploadTransport()
        let run = await Push.push([plan], environment: Push.environment(transport, concurrentSets: concurrentSets))
        #expect(run.items.count == 12)
        #expect(run.doneCount == 12)
        #expect(WatchSizeChangeFixtures.uploadsGoFirst(transport.log))
        #expect(transport.log.count { $0.hasPrefix("delete old-") } == 6)
        #expect(run.subtitle == "Sent. The new size is in every language, and the old set is off.")
    }

    @Test(arguments: [1, 6])
    func oneFailedUploadKeepsEveryLanguagesOldSet(concurrentSets: Int) async {
        let transport = FakeScreenshotUploadTransport(.init(timeouts: ["de-DE-b": 1]))
        let run = await Push.push([plan], environment: Push.environment(transport, concurrentSets: concurrentSets))
        #expect(run.failedCount == 1)
        // Only the image that failed is taken out, to be sent again.
        #expect(!transport.log.contains { $0.hasPrefix("delete old-") })
        #expect(deletes(run, in: "de-DE") == Array(repeating: .notSent("Not deleted: an image in this set didn’t go."), count: 2))
        for other in ["en-US", "ja"] {
            #expect(deletes(run, in: other) == Array(repeating: .notSent("Not deleted: an image in German didn’t go."), count: 2), "\(other)")
        }

        run.retryFailed()
        await run.waitUntilFinished()
        #expect(run.doneCount == 12)
        #expect(WatchSizeChangeFixtures.uploadsGoFirst(transport.log))
    }

    @Test func aDroppedConnectionDeletesNothing() async {
        let transport = FakeScreenshotUploadTransport(.init(offline: ["ja-a"]))
        let run = await Push.push([plan], environment: Push.environment(transport))
        #expect(!transport.log.contains { $0.hasPrefix("delete") })
        for locale in Fixtures.locales {
            #expect(!deletes(run, in: locale).contains(.done), "\(locale)")
        }
    }

    @Test func anImageAppleCantProcessKeepsThemToo() async {
        let transport = FakeScreenshotUploadTransport(.init(processingFailures: ["ja-b"]))
        _ = await Push.push([plan], environment: Push.environment(transport, concurrentSets: 6))
        #expect(!transport.log.contains { $0.hasPrefix("delete old-") })
    }

    /// Going back is the same in reverse.
    @Test func restoringSendsThePreviousSetFirst() async {
        let state = ScreenshotPushState(restores: Fixtures.draft().requests)
        let plan = Fixtures.plan(Fixtures.pushed, live: Fixtures.newLive, state: state)
        let transport = FakeScreenshotUploadTransport()
        let run = await Push.push([plan], environment: Push.environment(transport, concurrentSets: 6))
        #expect(run.doneCount == 12)
        #expect(transport.log.count { $0.hasPrefix("create-set APP_WATCH_SERIES_7") } == 3)
        #expect(transport.log.count { $0.hasPrefix("delete new-") } == 6)
        #expect(WatchSizeChangeFixtures.uploadsGoFirst(transport.log))
        #expect(run.subtitle == "Sent. The previous screenshots are back in every language.")
    }
}
#endif
