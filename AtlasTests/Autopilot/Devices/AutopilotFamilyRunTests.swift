//
//  AutopilotFamilyRunTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// A run of an app only for Mac, Apple Vision Pro or Apple Watch, from the
/// plan the assistant picks up to the set in Review & Push.
@MainActor
@Suite("Autopilot run · apps that aren't on iPhone")
struct AutopilotFamilyRunTests {
    private let center = AutopilotTestFixtures.center()
    private let services: SampleScreenshotsServices
    private let context: AutopilotContext
    private let appID = AutopilotTestFixtures.appID

    init() {
        services = AutopilotTestFixtures.services(center)
        context = AutopilotTestFixtures.context(services)
    }

    private var run: AutopilotRun? { center.run(for: appID) }

    /// Picks the run up and sends a capture of everything next_step asks
    /// for.
    private func captureAll() async throws -> [AutopilotCaptureTarget] {
        center.pickUp(appID: appID, client: AutopilotTestFixtures.client, environment: nil)
        var asked: [AutopilotCaptureTarget] = []
        // The rehearsal's languages first, then the others.
        for _ in 0..<2 {
            guard case let .capture(targets, _) = await center.nextStep(appID: appID, client: AutopilotTestFixtures.client) else { break }
            for target in targets {
                _ = try await center.receiveCapture(
                    appID: appID, file: FamilyPlanFixtures.file(for: target),
                    report: AutopilotCaptureReport(target: target, attempt: 1, score: 0.9, notes: ""), context: context
                )
            }
            asked += targets
        }
        return asked
    }

    @Test(arguments: FamilyPlanFixtures.withoutIPhone)
    func theRunEndsWithItsSetReady(family: AppScreenshotFamily) async throws {
        center.install(FamilyPlanFixtures.run(.waiting, family))
        let asked = try await captureAll()
        #expect(asked.count == 2)
        #expect(Set(asked.map(\.displayType)) == [family.mainDisplay], "Nothing waits for iPhone")

        let run = try #require(run)
        #expect(run.stage == .ready)
        #expect(run.openProblems.isEmpty)
        #expect(run.chosenDirection != nil)
        #expect(await center.nextStep(appID: appID, client: AutopilotTestFixtures.client) == .done)

        let document = try await services.document(for: AutopilotTestFixtures.app, primaryLocale: .englishUS)
        let captures = document.captures.captures.filter { $0.source == .autopilot }
        #expect(captures.count == 2)
        #expect(Set(captures.map(\.displayType)) == [family.mainDisplay])
        #expect(document.template != nil)
        if family != .mac {
            #expect(document.screens(on: family.mainDisplay)?.map(\.name) == ["Today", "Week"])
        }
        // A window carries its own slot's caption; the watch none.
        #expect(document.captionSlot(1, on: family.mainDisplay) == (family == .watch ? nil : 1))
    }

    /// Apple Watch's screenshots are the captures: even with the stop on,
    /// there's no look to choose.
    @Test func appleWatchAloneNeverStopsToChoose() async throws {
        var start = FamilyPlanFixtures.run(.waiting, .watch)
        start.plan.stopsToChoose = true
        center.install(start)
        _ = try await captureAll()
        #expect(run?.stage == .ready)
        #expect(run?.directions.count == 1)
        #expect(run?.overflows.isEmpty == true)
    }

    @Test func aMacAppStopsToChooseLikeAnIPhoneOne() async throws {
        var start = FamilyPlanFixtures.run(.waiting, .mac)
        start.plan.stopsToChoose = true
        center.install(start)
        _ = try await captureAll()
        #expect(run?.stage == .choose)
        #expect(run?.directions.count == TemplateStarter.simple.count)
    }

    /// Captions are checked on the devices that show them: missing ones in
    /// an Apple Vision Pro app are asked for, on its slots.
    @Test func missingTranslationsAreAskedForOnTheAppsDevice() async throws {
        center.install(FamilyPlanFixtures.run(.waiting, .vision, locales: ["en-US", "th"]))
        _ = try await captureAll()
        let run = try #require(run)
        #expect(run.stage == .localize)
        #expect(run.overflows.map(\.locale) == ["th", "th"])
        #expect(Set(run.overflows.map(\.displayType)) == [.visionPro])
    }

    /// Its only device can't be left out to go on.
    @Test(arguments: FamilyPlanFixtures.withoutIPhone)
    func theOnlyDeviceIsNeverLeftOut(family: AppScreenshotFamily) async {
        center.install(FamilyPlanFixtures.run(.capture, family))
        await center.leaveOut(family.mainDisplay, appID: appID, context: context)
        #expect(run?.plan.displayTypes == [family.mainDisplay])
    }
}
#endif
