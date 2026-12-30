//
//  ScreenshotPushNextVersionTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Images for a version the same push creates: they wait for it, go into
/// its own sets, and never touch the App Store's version.
@MainActor
@Suite("Screenshots for a version the push creates")
struct ScreenshotPushNextVersionTests {
    private typealias Fixtures = NextVersionImageFixtures
    private typealias Push = ScreenshotPushTestFixtures

    private let transport = FakeScreenshotUploadTransport()

    private func push(_ group: ScreenshotPlanGroup, _ environment: ScreenshotPushEnvironment) async -> ScreenshotPushRun {
        await Push.push([Fixtures.plan(group)], environment: environment)
    }

    @Test func theyReplaceItsCopiesNotTheAppStores() async {
        let run = await push(
            Fixtures.group(live: 3, slots: [0, 1]), Fixtures.environment(transport, targets: [Fixtures.target(Fixtures.copy(count: 3))])
        )
        #expect(run.doneCount == 2)
        #expect(transport.log.first == "reserve de-DE_iPhone_1_Today.png copy-set")
        #expect(transport.log.filter { $0.hasPrefix("delete") }.sorted() == ["delete copy-0", "delete copy-1"])
        #expect(transport.log.last == "reorder copy-set shot-1,shot-2,copy-2")
        #expect(!transport.log.contains { $0.contains("live-de-DE") || $0.contains("set-de-DE") })
    }

    @Test func aNewSetGoesInItsLanguage() async {
        let run = await push(Fixtures.group(live: 0, slots: [0]), Fixtures.environment(transport, targets: [Fixtures.target(nil)]))
        #expect(run.doneCount == 1)
        #expect(transport.log.first == "create-set APP_IPHONE_67 new-loc-de")
    }

    /// App Store Connect copies them one by one: nothing is sent until all
    /// are there.
    @Test func aCopyThatComesLateIsWaitedFor() async {
        let targets = [Fixtures.target(Fixtures.copy(count: 1)), Fixtures.target(Fixtures.copy(count: 3))]
        let run = await push(Fixtures.group(live: 3, slots: [0]), Fixtures.environment(transport, targets: targets))
        #expect(run.doneCount == 1)
        #expect(transport.log.contains("delete copy-0"))
    }

    @Test func aCopyThatNeverComesSendsNothing() async {
        let run = await push(
            Fixtures.group(live: 3, slots: [0]), Fixtures.environment(transport, targets: [Fixtures.target(Fixtures.copy(count: 1))])
        )
        #expect(run.items.first?.status.failureText == "App Store Connect is still copying the screenshots to 1.4. Retry in a few minutes.")
        #expect(transport.log.isEmpty)
    }

    /// Someone started 1.4 with other screenshots: they're not replaced.
    @Test func aVersionSomeoneStartedKeepsItsOwn() async {
        let environment = Fixtures.environment(transport, isNew: false, targets: [Fixtures.target(Fixtures.copy(count: 1))])
        let run = await push(Fixtures.group(live: 3, slots: [0]), environment)
        #expect(run.items.first?.status.failureText == "1.4 has other screenshots in App Store Connect now. Refresh, review and push again.")
        #expect(transport.log.isEmpty)
    }

    /// The version wasn't created: its row says why, the images wait, and
    /// Retry sends them once it's there.
    @Test func withoutTheVersionTheyWaitForTheRetry() async {
        let target = Fixtures.target(Fixtures.copy(count: 3))
        var environment = Fixtures.environment(transport, targets: [target])
        let made = TestSwitch(false)
        environment.nextVersion = { _, version in
            guard made.isOn else { throw QueuedVersionPlaceholder.CreationFailed(versionString: version.versionString) }
            return MadeAppStoreVersion(id: "ver14", versionString: version.versionString, isNew: true)
        }
        let run = await push(Fixtures.group(live: 3, slots: [0, 1]), environment)
        #expect(run.failedCount == 0)
        #expect(run.items.allSatisfy { $0.status == .notSent("Version 1.4 wasn’t created, so this wasn’t sent. It goes with the next push.") })
        #expect(run.waitsForVersion)
        #expect(transport.log.isEmpty)

        made.isOn = true
        run.retryFailed()
        await run.waitUntilFinished()
        #expect(run.doneCount == 2)
        #expect(!run.waitsForVersion)
    }
}
#endif
