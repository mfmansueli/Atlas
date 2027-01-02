//
//  FamilyPlanFixtures.swift
//  AtlasTests
//

#if DEBUG
import Foundation
@testable import Atlas

/// Plans of apps only for Mac, Apple Vision Pro or Apple Watch, and the
/// captures a run of them receives.
@MainActor
enum FamilyPlanFixtures {
    /// The families without iPhone.
    nonisolated static let withoutIPhone: [AppScreenshotFamily] = [.mac, .vision, .watch]

    static func support(_ family: AppScreenshotFamily) -> AutopilotSupport {
        AutopilotSupport(family: family, devices: family == .iOS ? [] : [family.mainDisplay])
    }

    /// Today and Week on the family's device, in English; on Apple Watch
    /// they're its own screens, without captions.
    static func plan(_ family: AppScreenshotFamily, locales: [String] = ["en-US"]) -> AutopilotPlan {
        var plan = AutopilotTestFixtures.smallPlan
        plan.localeCodes = locales
        plan.displayTypes = [family.mainDisplay]
        plan.stopsToPick = false
        plan.stopsToChoose = false
        if family == .watch {
            plan.setScreens(plan.screens.map { AutopilotScreen(id: "watch-\($0.id)", name: $0.name, steps: $0.steps) }, on: .watch)
            plan.screens = []
        }
        return plan
    }

    static func run(_ stage: AutopilotStage, _ family: AppScreenshotFamily, locales: [String] = ["en-US"]) -> AutopilotRun {
        AutopilotTestFixtures.run(stage, plan: plan(family, locales: locales))
    }

    /// A file of the size the device's captures have.
    static func file(for target: AutopilotCaptureTarget) -> CaptureFile {
        CaptureFile(id: "png-\(target.screenID)-\(target.locale)", pixelSize: target.displayType.defaultPixelSize)
    }

    /// The versions of an app that has only `platform`'s.
    static func versions(platform: String) -> [StorePageVersion] {
        [StorePageVersion(id: "\(platform)-14", listingVersion: ListingVersion("1.4", state: .prepareForSubmission), platform: platform)]
    }

    /// `workspace` with Lumen read as an app that has only `platforms`'
    /// versions.
    static func workspace(_ workspace: MCPWorkspace, platforms: [String]) -> MCPWorkspace {
        var workspace = workspace
        let store = StoreVersionStore(queue: workspace.changes)
        store.note(versions: platforms.flatMap(versions(platform:)), for: AutopilotTestFixtures.appID)
        workspace.versions = store
        return workspace
    }
}
#endif
