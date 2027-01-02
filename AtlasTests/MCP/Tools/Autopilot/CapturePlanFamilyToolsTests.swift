//
//  CapturePlanFamilyToolsTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The Autopilot tools in an app that isn't on iPhone: one device, its
/// screens, and how it's captured without an iPhone beside it.
@MainActor
@Suite("MCP · the capture plan of an app that isn't on iPhone")
struct CapturePlanFamilyToolsTests {
    private static func plan(_ family: AppScreenshotFamily) async throws -> JSONValue {
        try await MCPAutopilotFixtures(FamilyPlanFixtures.run(.waiting, family)).call(GetCapturePlanTool()).result
    }

    private static func device(_ plan: JSONValue) -> JSONValue? { plan["devices"]?.arrayValue?.first }

    @Test(arguments: FamilyPlanFixtures.withoutIPhone)
    func itListsOnlyTheAppsDevice(family: AppScreenshotFamily) async throws {
        let plan = try await Self.plan(family)
        #expect(plan["devices"]?.arrayValue?.compactMap { $0["displayType"]?.stringValue } == [family.mainDisplay.mcpValue])
        #expect(plan["total"] == 2)
        let how = try #require(Self.device(plan)?["how"]?.stringValue)
        #expect(!how.contains("as on iPhone") && !how.contains("simctl pair"))
    }

    /// The set's screens are in the plan's list; only Apple Watch's are the
    /// device's own.
    @Test(arguments: FamilyPlanFixtures.withoutIPhone)
    func theScreensAreInOnePlace(family: AppScreenshotFamily) async throws {
        let plan = try await Self.plan(family)
        let set = plan["screens"]?.arrayValue?.count
        let own = Self.device(plan)?["screens"]?.arrayValue?.count
        #expect(set == (family == .watch ? 0 : 2))
        #expect(own == (family == .watch ? 2 : nil))
    }

    /// Nothing for a simulator, and the person's own appearance stays.
    @Test func aMacAppsPlanHasNoSimulatorToSetUp() async throws {
        let plan = try await Self.plan(.mac)
        #expect(plan["thisMac"] == nil)
        #expect(plan["simulatorSetup"]?["commands"] == [])
        #expect(plan["simulatorSetup"]?["lightAppearance"] == false)
        #expect(plan["simulatorSetup"]?["alerts"] == nil)
        #expect(try await Self.plan(.vision)["thisMac"] != nil)
    }

    @Test func anIPhoneAppsPlanKeepsItsTexts() {
        let plan = AutopilotTestFixtures.smallPlan
        for display in ScreenshotDisplayType.studio {
            #expect(AutopilotRun.howToCapture(display, in: plan) == AutopilotRun.howToCapture(display))
        }
    }

    // MARK: - Captures and steps

    /// The device can be left out of report_capture: it's the app's.
    @Test func nextStepAsksForTheAppsDevice() async throws {
        let fixtures = MCPAutopilotFixtures(FamilyPlanFixtures.run(.waiting, .vision))
        _ = try await fixtures.call(GetCapturePlanTool())
        guard case let .capture(targets, _) = await fixtures.center.nextStep(appID: MCPAutopilotFixtures.appID, client: "Claude Code") else {
            Issue.record("Expected captures")
            return
        }
        #expect(targets.map(\.displayType) == [.visionPro, .visionPro])
    }

    // MARK: - update_capture_plan

    @Test func screensGoToTheAppsOneList() async throws {
        for family in FamilyPlanFixtures.withoutIPhone {
            let fixtures = MCPAutopilotFixtures(FamilyPlanFixtures.run(.waiting, family))
            let outcome = try await fixtures.call(UpdateCapturePlanTool(), [
                "screens": [["name": "Insights", "steps": "window “Insights”", "caption": "See your week"]],
            ])
            #expect(outcome.result["status"] == "updated")
            let screens = try #require(fixtures.run?.plan.screens(on: family.mainDisplay))
            #expect(screens.map(\.name) == ["Today", "Week", "Insights"])
            #expect(fixtures.run?.plan.displayTypes == [family.mainDisplay])
        }
    }

    @Test func aDeviceOutsideThePlanIsRefusedWithTheOneThereIs() async throws {
        let fixtures = MCPAutopilotFixtures(FamilyPlanFixtures.run(.waiting, .mac))
        let outcome = try await fixtures.call(UpdateCapturePlanTool(), [
            "screens": [["device": "watch", "name": "Rings", "steps": "open the watch app"]],
        ])
        let reason = outcome.result["refused"]?.arrayValue?.first?["reason"]?.stringValue
        #expect(reason == "Apple Watch isn’t in this plan. Its screens are for mac.")
        #expect(fixtures.run?.plan.screens.map(\.name) == ["Today", "Week"])
    }

    /// An iPhone app's Apple Watch screens the person added stay when the
    /// assistant chooses the watch's, as iPhone's do.
    @Test func replacingTheWatchScreensKeepsTheOnesThePersonAdded() async throws {
        var plan = FamilyPlanFixtures.plan(.watch)
        plan.displayTypes = [.iPhone, .watch]
        plan.screens = AutopilotTestFixtures.smallPlan.screens
        plan.choosesScreens = true
        var added = AutopilotScreen(id: "watch-rings", name: "Rings", steps: "open Rings")
        added.origin = .person
        plan.setScreens(plan.screens(on: .watch) + [added], on: .watch)
        let fixtures = MCPAutopilotFixtures(AutopilotTestFixtures.run(.waiting, plan: plan))
        let outcome = try await fixtures.call(UpdateCapturePlanTool(), [
            "replace": true, "screens": [["device": "watch", "name": "Streak", "steps": "open Streak"]],
        ])
        #expect(outcome.result["status"] == "updated")
        #expect(fixtures.run?.plan.screens(on: .watch).map(\.name) == ["Streak", "Rings"])
        #expect(fixtures.run?.plan.screens.map(\.name) == ["Today", "Week"])
    }

    /// Its version is an iOS one: only the build says it has nothing but the
    /// watch app.
    @Test func aWatchOnlyAppsBuildSaysWhatItRunsOn() async {
        var workspace = FamilyPlanFixtures.workspace(MCPAutopilotFixtures().workspace, platforms: ["IOS"])
        workspace.services.storePage = FamilyDebugStorePageServices(family: .watch, base: SampleStorePageServices())
        let devices = await MCPScreenshotDevices.load(for: AutopilotTestFixtures.app, document: nil, in: workspace)
        #expect(devices.family == .watch)
        #expect(await devices.listed() == [.watch])
        #expect(!devices.mayTake(.iPhone))
    }

    // MARK: - propose_screens

    private static let screens: JSONValue = [["name": "Insights", "reason": "New in 1.4.", "steps": "window “Insights”"]]

    private static func propose(_ platform: String, device: String? = nil) async throws -> (MCPAutopilotFixtures, MCPToolOutcome) {
        let fixtures = MCPAutopilotFixtures()
        var arguments: [String: JSONValue] = ["screens": screens]
        if let device { arguments["device"] = .string(device) }
        let workspace = FamilyPlanFixtures.workspace(fixtures.workspace, platforms: [platform])
        return try await (fixtures, MCPScreenshotsFixtures.call(ProposeScreensTool(), arguments, in: workspace))
    }

    @Test func aVisionOSAppsWindowsCanBeSuggested() async throws {
        let (fixtures, outcome) = try await Self.propose("VISION_OS", device: "vision")
        #expect(outcome.result["status"] == "queued")
        #expect(fixtures.center.planProposals(for: MCPAutopilotFixtures.appID).screens(on: .iPhone).count == 1, "The set's, whatever its device")
    }

    @Test func aDeviceTheAppIsntOnIsRefusedNamingItsOwn() async throws {
        let (fixtures, outcome) = try await Self.propose("MAC_OS", device: "watch")
        #expect(outcome.result["status"] == "refused")
        #expect(outcome.result["reason"]?.stringValue == "Lumen Journal isn’t on Apple Watch. Its screenshots can be for mac.")
        #expect(fixtures.center.planProposals(for: MCPAutopilotFixtures.appID).isEmpty)
    }
}
#endif
