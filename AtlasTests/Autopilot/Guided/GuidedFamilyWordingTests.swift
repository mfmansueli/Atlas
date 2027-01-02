//
//  GuidedFamilyWordingTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The guided steps of an app that isn't on iPhone: nothing says iPhone or
/// Simulator where there's none.
@MainActor
@Suite("Guided Autopilot · apps that aren't on iPhone")
struct GuidedFamilyWordingTests {
    private static func rows(_ plan: AutopilotPlan, kept: Int = 0) -> [GuidedTimelineRow] {
        GuidedPlanTimeline.rows(plan: plan, client: "Claude Code", design: .none, brand: nil, kept: kept)
    }

    // MARK: - Here's the plan

    @Test func aMacAppIsCapturedOnThisMac() {
        let plan = FamilyPlanFixtures.plan(.mac)
        #expect(Self.rows(plan).first?.title == "Captures 2 screens on this Mac")
        #expect(Self.rows(plan, kept: 1).first?.title == "Reuses 1 captures, captures 1 more on this Mac")
        #expect(GuidedPlanTimeline.simulatorLine(plan).hasPrefix("This Mac: each language"))

        var one = plan
        one.screens.removeLast()
        #expect(Self.rows(one).first?.title == "Captures 1 screen on this Mac")
    }

    @Test func appleVisionProStillUsesSimulator() {
        let rows = Self.rows(FamilyPlanFixtures.plan(.vision))
        #expect(rows.first?.title == "Captures 2 screens in Simulator")
        #expect(rows.contains { $0.kind == .design })
    }

    /// Nothing to design, choose or translate: the captures are checked,
    /// and the review is the only stop.
    @Test func appleWatchAloneIsCapturedAndChecked() {
        var plan = FamilyPlanFixtures.plan(.watch, locales: ["en-US", "de-DE"])
        plan.stopsToChoose = true
        let rows = Self.rows(plan)
        #expect(rows.map(\.kind) == [.capture, .localize, .review])
        #expect(rows[1].title == "Checks every capture in 2 languages")
        #expect(rows.last?.time == "the only stop")
        #expect(GuidedPlanTimeline.stopCount(plan) == 1)
        #expect(Self.rows(FamilyPlanFixtures.plan(.watch))[1].title == "Checks every capture in English (U.S.)")
    }

    @Test(arguments: FamilyPlanFixtures.withoutIPhone)
    func noRowNamesIPhone(family: AppScreenshotFamily) {
        for row in Self.rows(FamilyPlanFixtures.plan(family)) {
            #expect(!(row.title + row.detail).contains("iPhone"), "\(row.title): \(row.detail)")
        }
    }

    @Test func theEstimateLeavesOutTheDesignAppleWatchDoesntHave() {
        let watch = FamilyPlanFixtures.plan(.watch)
        #expect(AutopilotEstimate.designMinutes(for: watch, by: .claudeDesign) == 0)
        #expect(AutopilotEstimate.summary(for: watch, design: .claudeDesign).hasSuffix("about 1 min on this Mac"))
        #expect(AutopilotEstimate.designMinutes(for: FamilyPlanFixtures.plan(.mac), by: .claudeDesign) == 3)
    }

    // MARK: - Making it

    @Test func makingAMacAppsSetNeverSaysSimulator() {
        let now = AutopilotTestFixtures.now
        let waiting = GuidedRunProgress.make(FamilyPlanFixtures.run(.waiting, .mac), now: now)
        #expect(waiting.line.hasPrefix("Claude Code opens the project"))
        #expect(!waiting.line.contains("Simulator"))

        var run = FamilyPlanFixtures.run(.capture, .mac)
        AutopilotTestFixtures.captureAll(&run, except: Set(run.plan.targets.suffix(1)))
        let capturing = GuidedRunProgress.make(run, now: now.addingTimeInterval(60))
        #expect(capturing.title == "Capturing on this Mac")
        #expect(capturing.fraction == 0.5)

        let vision = GuidedRunProgress.make(FamilyPlanFixtures.run(.waiting, .vision), now: now)
        #expect(vision.line.contains("starts Simulator"))
    }

    // MARK: - This Mac

    /// A Mac app runs here directly: an older helper or an unread Mac holds
    /// nothing.
    @Test(arguments: [MacSimulators.State.unknown, .checking, .noHelper, .oldHelper, .failed("No Xcode")])
    func aMacAppWaitsForNoSimulator(state: MacSimulators.State) {
        let check = GuidedMacCheck(displays: [.mac], state: state)
        #expect(!check.needsSimulators)
        #expect(!check.blocksStart)
        #expect(!check.helperCantCheck)
        #expect(check.summary == "Ready")
    }

    @Test func besideAnotherDeviceTheSimulatorsStillCount() {
        #expect(GuidedMacCheck(displays: [.mac, .visionPro], state: .oldHelper).blocksStart)
    }

    // MARK: - Checks

    @Test func thePreflightFollowsTheDevices() {
        #expect(AutopilotPreflight.checks(for: AutopilotTestFixtures.smallPlan) == AutopilotPreflight.checks)
        let mac = AutopilotPreflight.checks(for: FamilyPlanFixtures.plan(.mac)).joined(separator: "\n")
        #expect(!mac.contains("simctl"))
        #expect(!mac.contains("iPhone"))
        let vision = AutopilotPreflight.checks(for: FamilyPlanFixtures.plan(.vision)).joined(separator: "\n")
        #expect(vision.contains("Every planned device has a simulator"))
        #expect(!vision.contains("iPhone Duo"))
    }

    /// Apple Watch's screenshots have no caption to fit.
    @Test func theReviewOfAppleWatchAloneTalksAboutCaptures() {
        var run = FamilyPlanFixtures.run(.ready, .watch)
        AutopilotTestFixtures.captureAll(&run)
        for code in run.plan.localeCodes { run.localeStatus[code] = .fits(note: nil) }
        let checks = GuidedReviewChecks.checks(for: .screenshots, run: run)
        #expect(!checks.contains { $0.id == "fits" })
        #expect(!checks.isEmpty)
    }
}
#endif
