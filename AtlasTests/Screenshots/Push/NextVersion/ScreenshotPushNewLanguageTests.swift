//
//  ScreenshotPushNewLanguageTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Images whose language the push adds to the version it creates: nothing is
/// sent until the page is made, then the set is made in it.
@MainActor
@Suite("Screenshots for a language the push adds")
struct ScreenshotPushNewLanguageTests {
    private typealias Fixtures = NextVersionImageFixtures
    private typealias Push = ScreenshotPushTestFixtures

    private let transport = FakeScreenshotUploadTransport()
    private static let notListed = ScreenshotSetMove.Target(localizations: [:], live: LiveScreenshots())

    /// German's two images, new to the app, waiting for its page.
    private static var group: ScreenshotPlanGroup {
        var group = Fixtures.group(live: 0, slots: [0, 1])
        group.localizationID = nil
        group.waitsForPage = "page.de"
        return group
    }

    @Test func theSetIsMadeInThePage() async {
        var asked: [PendingChange.ID] = []
        var environment = Fixtures.environment(transport, targets: [Fixtures.target(nil)])
        environment.nextPage = { page in
            asked.append(page)
            return true
        }
        let run = await Push.push([Fixtures.plan(Self.group)], environment: environment)
        #expect(asked == ["page.de"])
        #expect(run.doneCount == 2)
        #expect(transport.log.first == "create-set APP_IPHONE_67 new-loc-de")
    }

    /// Its page wasn't in the push, or failed: the images say so and wait.
    @Test func withoutThePageNothingIsSentUntilTheRetry() async {
        let page = TestSwitch(false)
        var environment = Fixtures.environment(transport, targets: [Fixtures.target(nil)])
        environment.nextPage = { _ in page.isOn }
        let run = await Push.push([Fixtures.plan(Self.group)], environment: environment)
        #expect(run.failedCount == 0)
        #expect(!run.items.contains { $0.status != .notSent("German wasn’t added to version 1.4, so this wasn’t sent. It goes with the next push.") })
        #expect(run.waitsForVersion)
        #expect(transport.log.isEmpty)

        page.isOn = true
        run.retryFailed()
        await run.waitUntilFinished()
        #expect(run.doneCount == 2)
    }

    /// App Store Connect lists the page a moment later, also in a version
    /// that was there already.
    @Test(arguments: [true, false])
    func aPageThatComesLateIsWaitedFor(isNew: Bool) async {
        var environment = Fixtures.environment(transport, isNew: isNew, targets: [Self.notListed, Fixtures.target(nil)])
        environment.nextPage = { _ in true }
        let run = await Push.push([Fixtures.plan(Self.group)], environment: environment)
        #expect(run.doneCount == 2)
    }

    @Test func aPageThatNeverComesSaysSo() async {
        var environment = Fixtures.environment(transport, targets: [Self.notListed])
        environment.nextPage = { _ in true }
        let run = await Push.push([Fixtures.plan(Self.group)], environment: environment)
        #expect(run.items.first?.status.failureText == "App Store Connect is still adding German to 1.4. Retry in a few minutes.")
        #expect(transport.log.isEmpty)
    }
}
#endif
