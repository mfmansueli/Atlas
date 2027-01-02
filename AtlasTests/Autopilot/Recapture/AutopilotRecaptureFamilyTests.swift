//
//  AutopilotRecaptureFamilyTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The plan a capture-only run follows when the set is an app's that isn't
/// on iPhone: from the captures of its own device.
@MainActor
@Suite("Autopilot recapture plan · apps that aren't on iPhone")
struct AutopilotRecaptureFamilyTests {
    /// Two captures in English on `display`, as its own screens when it
    /// has them.
    private static func document(_ display: ScreenshotDisplayType) -> ScreenshotsDocument {
        var document = ScreenshotsDocument.empty(primary: "en-US")
        document.slotNames = ["Today", "Week"]
        for slot in 0...1 {
            document.captures.add(ScreenshotsSampleData.capture(locale: "en-US", display: display, slot: slot))
        }
        if display.hasOwnScreens {
            document.setScreens(["Today", "Week"].enumerated().map { slot, name in
                DeviceScreen(name: name, captionSlot: display.hasCaptions ? slot : nil)
            }, on: display)
        }
        return document
    }

    private func plan(_ display: ScreenshotDisplayType) throws -> AutopilotPlan {
        try #require(AutopilotRecapturePlanFromCaptures(
            document: Self.document(display), primaryLocale: "en-US", versionString: "1.4"
        )).plan
    }

    @Test(arguments: FamilyPlanFixtures.withoutIPhone)
    func itIsPlannedOnTheAppsDevice(family: AppScreenshotFamily) throws {
        let display = family.mainDisplay
        let plan = try plan(display)
        #expect(plan.displayTypes == [display])
        #expect(plan.screens(on: display).map(\.name) == ["Today", "Week"])
        #expect(plan.targets.count == 2)
        #expect(plan.screens.isEmpty == (family == .watch), "Apple Watch has no set beside its own screens")
    }
}
#endif
