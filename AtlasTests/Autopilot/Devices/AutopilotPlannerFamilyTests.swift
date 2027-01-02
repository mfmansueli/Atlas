//
//  AutopilotPlannerFamilyTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Plans start from the devices the app has: one only for Apple Vision Pro
/// used to be planned on iPhone and iPhone Duo, and its run waited for
/// captures nobody could make.
@MainActor
@Suite("Autopilot planner · apps that aren't on iPhone")
struct AutopilotPlannerFamilyTests {
    private func plan(
        _ family: AppScreenshotFamily, document: ScreenshotsDocument? = nil, previous: AutopilotRun? = nil
    ) -> AutopilotPlan {
        AutopilotPlanner.plan(
            document: document, live: LiveScreenshots(), primaryLocale: .englishUS, localeCodes: ["en-US", "de-DE"],
            previous: previous, support: FamilyPlanFixtures.support(family)
        )
    }

    // MARK: - New plans

    @Test(arguments: [
        (AppScreenshotFamily.iOS, [ScreenshotDisplayType.iPhone, .iPhoneDuo, .iPad]), (.mac, [.mac]), (.vision, [.visionPro]), (.watch, [.watch]),
    ])
    func aNewPlanHasTheFamilysDevices(family: AppScreenshotFamily, devices: [ScreenshotDisplayType]) {
        let plan = plan(family)
        #expect(plan.displayTypes == devices)
        #expect(plan.localeCodes == ["en-US", "de-DE"])
        #expect(AutopilotPlanner.applyingRules(to: plan).displayTypes == devices)
    }

    @Test func aVisionOSAppsPlanTakesEveryScreenWithItsCaption() {
        let document = ScreenshotsSampleDocuments.standard
        let plan = plan(.vision, document: document)
        #expect(plan.screens.count == document.slotCount, "Not only the first three, as beside iPhone")
        #expect(plan.deviceScreens == nil)
        #expect(plan.screens.first?.caption.isEmpty == false)
    }

    @Test func anAppleWatchAppsPlanHasItsOwnScreensAndNoSet() {
        var document = ScreenshotsDocument.empty(primary: "en-US")
        document.setScreens([DeviceScreen(name: "Rings", captionSlot: nil), DeviceScreen(name: "Workout", captionSlot: nil)], on: .watch)
        let plan = plan(.watch, document: document)
        #expect(plan.screens.isEmpty)
        #expect(plan.screens(on: .watch).map(\.name) == ["Rings", "Workout"])
        #expect(plan.screens(on: .watch).map(\.id) == ["watch-rings-1", "watch-workout-2"])
    }

    @Test func aMacAppBesideAVisionOSOneStartsFromTheMac() {
        let support = AutopilotSupport(family: .mac, devices: [.mac, .visionPro])
        let plan = AutopilotPlanner.plan(
            document: ScreenshotsSampleDocuments.standard, live: LiveScreenshots(), primaryLocale: .englishUS,
            localeCodes: ["en-US"], previous: nil, support: support
        )
        #expect(plan.displayTypes == [.mac, .visionPro])
        #expect(plan.screens(on: .visionPro).count == AutopilotPlanner.visionScreenCount)
    }

    // MARK: - Plans saved before

    /// A visionOS app's plan from before, with iPhone in it: it moves to
    /// Apple Vision Pro and keeps its screens, steps and captions.
    @Test func aSavedPlanOnIPhoneMovesToTheAppsDevice() {
        var previous = AutopilotTestFixtures.run(.ready)
        previous.plan.setPlans(.iPhoneDuo, false)
        previous.plan.alsoMakes.makesAppPreview = true
        for family in [AppScreenshotFamily.mac, .vision] {
            let moved = plan(family, previous: previous)
            #expect(moved.displayTypes == [family.mainDisplay])
            #expect(moved.screens == previous.plan.screens)
            #expect(moved.leftOutDevices == nil)
            #expect(moved.deviceScreens == nil)
            #expect(moved.previewDisplays.isEmpty, "An App Preview is recorded on iPhone and iPad only")
        }
        let watch = plan(.watch, previous: previous)
        #expect(watch.displayTypes == [.watch])
        #expect(watch.screens.isEmpty)
        #expect(watch.screens(on: .watch).map(\.steps) == previous.plan.screens.map(\.steps))
    }

    @Test(arguments: FamilyPlanFixtures.withoutIPhone)
    func aSavedPlanThatFitsStays(family: AppScreenshotFamily) {
        let previous = FamilyPlanFixtures.run(.ready, family, locales: ["en-US", "de-DE"])
        let again = plan(family, previous: previous)
        #expect(again.displayTypes == previous.plan.displayTypes)
        #expect(again.screens == previous.plan.screens)
        #expect(again.deviceScreens == previous.plan.deviceScreens)
    }

    @Test func anAppThatGainsAnIOSVersionGainsIPhone() {
        let again = plan(.iOS, previous: FamilyPlanFixtures.run(.ready, .mac))
        #expect(again.displayTypes == [.iPhone, .iPhoneDuo, .iPad, .mac])
        #expect(again.screens.map(\.name) == ["Today", "Week"])
    }

    /// An open plan on iPhone gives its place to the new one only when it's
    /// planned around a device the app doesn't have.
    @Test func anOpenPlanOnIPhoneGivesItsPlace() {
        let center = AutopilotTestFixtures.center()
        center.install(AutopilotTestFixtures.run(.plan))
        let moved = center.prepare(appID: AutopilotTestFixtures.appID, versionString: "1.5", plan: FamilyPlanFixtures.plan(.vision))
        #expect(moved.id == "run-1")
        #expect(moved.plan.displayTypes == [.visionPro])

        center.install(FamilyPlanFixtures.run(.plan, .mac))
        var other = FamilyPlanFixtures.plan(.mac)
        other.screens = []
        let kept = center.prepare(appID: AutopilotTestFixtures.appID, versionString: "1.5", plan: other)
        #expect(kept.plan.screens.count == 2, "The open plan stays as the person left it")
    }

    // MARK: - What the app runs on

    /// The project says iPad, Apple Watch and Apple Vision Pro; App Store
    /// Connect has only a macOS version to put screenshots on.
    @Test func withoutAnIOSVersionOnlyItsPlatformsCount() {
        let support = AutopilotSupport.make(
            family: .mac, profile: DebugAppSupport.lumen, declined: [], storeLocales: ["en-US"], hasVisionVersion: false,
            hasMacVersion: true, live: ScreenshotsSampleDocuments.live
        )
        #expect(support.family == .mac)
        #expect(support.devices == [.mac])
        #expect(!support.newLocaleCodes.isEmpty, "Its languages still count")
    }
}
#endif
