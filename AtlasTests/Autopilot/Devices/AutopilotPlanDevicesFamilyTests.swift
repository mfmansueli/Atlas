//
//  AutopilotPlanDevicesFamilyTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Which device a plan is made around, and which have screens of their own
/// in it.
@MainActor
@Suite("Autopilot plan · apps that aren't on iPhone")
struct AutopilotPlanDevicesFamilyTests {
    @Test(arguments: AppScreenshotFamily.allCases)
    func thePlanGoesAroundTheFamilysDevice(family: AppScreenshotFamily) {
        let plan = FamilyPlanFixtures.plan(family)
        #expect(plan.mainDisplay == family.mainDisplay)
        #expect(plan.mustPlan(family.mainDisplay))
        #expect(plan.screens(on: family.mainDisplay).map(\.name) == ["Today", "Week"])
        #expect(plan.targets.count == 2)
        #expect(plan.screensPerLanguage == 2)
        #expect(plan.distinctScreenCount == 2)
        #expect(plan.showsOnlyCaptures == (family == .watch))
        #expect(plan.capturesOnlyOnMac == (family == .mac))
        #expect(plan.captionedDisplays == (family == .watch ? [] : [family.mainDisplay]))
    }

    @Test func aVisionOSAppsWindowsAreTheSet() {
        let plan = FamilyPlanFixtures.plan(.vision)
        #expect(plan.takesSetScreens(.visionPro))
        #expect(plan.ownScreenDisplays.isEmpty)
        #expect(plan.takesNewScreens(on: .visionPro))
        #expect(plan.newScreenID(named: "Insights", on: .visionPro) == "insights")
    }

    @Test func besideIPhoneOrMacAppleVisionProHasItsOwnWindows() {
        var plan = AutopilotTestFixtures.smallPlan
        plan.setPlans(.visionPro, true)
        #expect(!plan.takesSetScreens(.visionPro))
        #expect(plan.ownScreenDisplays == [.visionPro])
        #expect(!plan.takesNewScreens(on: .visionPro))
        plan.displayTypes = [.mac, .visionPro]
        #expect(plan.mainDisplay == .mac)
        #expect(!plan.takesSetScreens(.visionPro))
    }

    /// Turning its only device off would leave a run with nothing to
    /// capture.
    @Test(arguments: FamilyPlanFixtures.withoutIPhone)
    func theOnlyDeviceStays(family: AppScreenshotFamily) {
        var plan = FamilyPlanFixtures.plan(family)
        plan.setPlans(family.mainDisplay, false)
        #expect(plan.displayTypes == [family.mainDisplay])
        #expect(plan.leftOutDevices == nil)
    }

    @Test func iPhoneStaysAndIPadCanGoInAnIPhoneApp() {
        var plan = AutopilotTestFixtures.smallPlan
        #expect(plan.mainDisplay == .iPhone)
        plan.setPlans(.iPhone, false)
        plan.setPlans(.iPad, false)
        #expect(plan.displayTypes == [.iPhone])
    }

    /// Apple Watch has no look to choose, whatever a saved plan says.
    @Test func appleWatchAloneKeepsTheLook() {
        var plan = FamilyPlanFixtures.plan(.watch)
        plan.screenshotStyle = .free
        #expect(plan.screenshotStyle == .keep)
        plan.displayTypes = [.iPhone, .watch]
        #expect(plan.screenshotStyle == .free)
    }
}
#endif
