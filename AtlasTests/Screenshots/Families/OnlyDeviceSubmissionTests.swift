//
//  OnlyDeviceSubmissionTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// What stops a submission asks for the app's own device's screenshots, in
/// its words; an iPhone app's words don't change.
@MainActor
@Suite("Screenshots a submission needs, by app")
struct OnlyDeviceSubmissionTests {
    private typealias Fixtures = FamilyTestFixtures

    private func facts(_ family: AppScreenshotFamily, live: LiveScreenshots) async -> SubmissionFacts.Screenshots? {
        let model = await Fixtures.viewModel(family, live: live)
        return ReleaseViewModel.screenshotFacts(model, versionID: model.context.version.id ?? "")
    }

    @Test(arguments: [AppScreenshotFamily.mac, .vision, .watch])
    func itsOwnDeviceCounts(family: AppScreenshotFamily) async throws {
        let without = try #require(await facts(family, live: Fixtures.live(.iPhone)))
        #expect(without.displayType == family.mainDisplay)
        #expect(!without.hasAny)
        let with = try #require(await facts(family, live: Fixtures.live(family.mainDisplay)))
        #expect(with.hasAny)
    }

    @Test func anIPhoneAppNeedsAnyDevice() async throws {
        let none = try #require(await facts(.iOS, live: LiveScreenshots()))
        #expect(none == SubmissionFacts.Screenshots(primary: .englishUS, displayType: .iPhone, hasAny: false))
        #expect(try #require(await facts(.iOS, live: Fixtures.live(.iPad))).hasAny)
    }

    @Test(arguments: [
        (ScreenshotDisplayType.mac, "Mac"), (.visionPro, "Apple Vision Pro"), (.watch, "Apple Watch"),
    ])
    func theWordsNameTheDevice(display: ScreenshotDisplayType, name: String) throws {
        let blocker = SubmissionBlocker.screenshots(primary: .englishUK, displayType: display)
        #expect(blocker.phrase == "add \(name) screenshots in English (U.K.)")
        #expect(blocker.problemText == "It has no \(name) screenshot in English (U.K.).")
        #expect(blocker.promptSummary == "\(name) screenshots in English (U.K.)")
        #expect(try #require(blocker.check(version: "1.4")).title == "No \(name) screenshots in English (U.K.)")
        #expect(OverviewVersionBuilder.row(blocker).title == "Add \(name) screenshots")
        #expect(OverviewVersionBuilder.title(for: blocker, version: "1.4") == "Add \(name) screenshots to submit 1.4")
        #expect(blocker.destination == .section(.screenshots, .showScreenshotsLanguage("en-GB", displayType: display)))
    }

    @Test func anIPhoneAppsWordsStay() throws {
        let blocker = SubmissionBlocker.screenshots(primary: .englishUK, displayType: .iPhone)
        #expect(blocker.phrase == "add screenshots in English (U.K.)")
        #expect(blocker.problemText == "It has no screenshot in English (U.K.).")
        #expect(blocker.promptSummary == "screenshots in English (U.K.)")
        #expect(try #require(blocker.check(version: "1.4")).title == "No screenshots in English (U.K.)")
        #expect(OverviewVersionBuilder.row(blocker).title == "Add screenshots")
        #expect(OverviewVersionBuilder.title(for: blocker, version: "1.4") == "Add screenshots to submit 1.4")
    }
}
#endif
