//
//  OnlyDeviceScreenshotsTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Screenshots of an app only for Mac, Apple Vision Pro or Apple Watch: it
/// opens on that device, never speaks of iPhone, and an iPhone app's page
/// stays as it was.
@MainActor
@Suite("Screenshots of an app that isn't on iPhone")
struct OnlyDeviceScreenshotsTests {
    private typealias Fixtures = FamilyTestFixtures

    private nonisolated static let others: [AppScreenshotFamily] = [.mac, .vision, .watch]

    @Test(arguments: others)
    func itOpensOnItsOwnDevice(family: AppScreenshotFamily) async {
        let model = await Fixtures.viewModel(family)
        #expect(model.displayType == family.mainDisplay)
        #expect(model.renderedDisplays == [family.mainDisplay])
        #expect(model.pageDisplays == [family.mainDisplay])
        #expect(model.pageDevices == [family.mainDevice])
    }

    @Test(arguments: others)
    func anIPhoneOrIPadAskedForShowsItsOwnDevice(family: AppScreenshotFamily) async {
        let model = await Fixtures.viewModel(family)
        for display in ScreenshotDisplayType.standard {
            model.displayType = display
            #expect(model.displayType == family.mainDisplay)
        }
    }

    @Test func whatIsLiveOnIPhoneStillShows() async {
        let model = await Fixtures.viewModel(.mac, live: Fixtures.live(.iPhone))
        model.displayType = .iPhone
        #expect(model.displayType == .iPhone)
        #expect(model.pageDisplays.contains(.iPhone))
    }

    @Test func aDevicePickedEarlierFallsBackWhenTheAppChanges() async {
        let model = await Fixtures.viewModel(.iOS)
        model.displayType = .iPad
        await model.update(context: Fixtures.context(.mac))
        #expect(model.displayType == .mac)
        let untouched = await Fixtures.viewModel(.iOS)
        await untouched.update(context: Fixtures.context(.vision))
        #expect(untouched.displayType == .visionPro)
    }

    @Test(arguments: others)
    func theSetsHaveNoIPhoneOrIPadRows(family: AppScreenshotFamily) async {
        var document = SampleEveryDevice.document
        SampleEveryDevice.addMac(to: &document)
        let model = await Fixtures.viewModel(family, document: document)
        #expect(!model.matrix.displays.contains { $0.isStandard })
        #expect(model.matrix.displays.contains(family.mainDisplay))
        #expect(!model.matrix.cells.keys.contains { $0.displayType.isStandard })
        #expect(model.matrix.slotCount(on: .iPhone) == 0)
        #expect(!model.statusText.contains("both display types"))
    }

    @Test func thePushPlanHasOnlyItsDevice() {
        var document = ScreenshotsSampleDocuments.standard
        SampleEveryDevice.addMac(to: &document)
        let input = ScreenshotPushTestFixtures.input(document: document, live: LiveScreenshots(), context: Fixtures.context(.mac))
        let displays = Set(ScreenshotPushPlanner().plan(input).groups.map(\.displayType))
        #expect(displays == [.mac])
    }

    @Test func anIPhoneAppsPageIsAsBefore() async {
        let model = await Fixtures.viewModel(.iOS, document: ScreenshotsSampleDocuments.standard, live: ScreenshotsSampleDocuments.live)
        #expect(model.displayType == .iPhone)
        #expect(model.renderedDisplays == ScreenshotDisplayType.standard)
        #expect(model.pageDisplays.prefix(3) == [.iPhone, .iPhoneDuo, .iPad])
        #expect(model.statusText.contains("both display types"))
        #expect(model.matrix.displays == ScreenshotsTestFixtures.matrix(ScreenshotsSampleDocuments.standard).displays)
    }

    // MARK: - Restore

    /// The sheet has one tab for each device the push kept something for,
    /// whatever the app's own devices are (README-DS §33).
    @Test func restoreShowsTheDevicesThatWereKept() {
        func draft(_ kept: [ScreenshotDisplayType]) -> ScreenshotRestoreDraft {
            let images = kept.enumerated().map { index, display in
                ScreenshotBackupImage(
                    backupID: "b", locale: "en-US", displayType: display, position: 0, liveID: "l\(index)", fileName: "\(index).png",
                    origin: .uploadedByHand
                )
            }
            let backup = ScreenshotBackup(id: "b", appID: "a", date: ScreenshotsSampleData.liveDate, images: images)
            return .keptOnly(backup, codes: ["en-US"], primaryLocaleName: "English (U.S.)", problem: "Offline")
        }
        #expect(draft([.mac]).displays == [.mac])
        #expect(Set(draft([.visionPro, .mac]).displays) == [.mac, .visionPro])
        #expect(draft([.iPhone]).displays == [.iPhone])
        #expect(draft([]).displays.isEmpty)
    }
}
#endif
