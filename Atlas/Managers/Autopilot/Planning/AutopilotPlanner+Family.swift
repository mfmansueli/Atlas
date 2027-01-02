//
//  AutopilotPlanner+Family.swift
//  Atlas
//

import Foundation

/// A plan around the devices the app has. Plans used to start from iPhone
/// and iPhone Duo in every app, so a run of a visionOS app waited for iPhone
/// captures nobody could make.
extension AutopilotPlanner {
    /// `plan`, saved before, on `devices`, the ones the app's family has:
    /// as it is when it already fits. One made with iPhone for an app
    /// without it moves to the app's own device with its screens, and one
    /// made before the app had an iOS version gains iPhone.
    static func following(_ support: AutopilotSupport, devices: [ScreenshotDisplayType], in plan: AutopilotPlan) -> AutopilotPlan {
        guard !support.family.hasIPhoneAndIPad else {
            guard !plan.displayTypes.contains(.iPhone) else { return plan }
            var plan = plan
            let leftOut = plan.leftOutDevices ?? []
            plan.displayTypes = ScreenshotDisplayType.studio.filter { display in
                plan.displayTypes.contains(display) || (devices.contains(display) && !leftOut.contains(display))
            }
            return plan
        }
        let main = support.family.mainDisplay
        guard plan.displayTypes.isEmpty || !plan.displayTypes.allSatisfy(devices.contains) else { return plan }
        var moved = plan
        moved.displayTypes = devices.filter { $0 == main || plan.displayTypes.contains($0) }
        if support.family == .watch {
            // Its screenshots are the captures: no captions to keep.
            if plan.screens(on: .watch).isEmpty {
                moved.setScreens(plan.screens.map { AutopilotScreen(id: "watch-\($0.id)", name: $0.name, steps: $0.steps) }, on: .watch)
            }
            moved.screens = []
        } else if plan.screens.isEmpty {
            moved.screens = plan.screens(on: main).map { screen in
                AutopilotScreen(id: screen.id, name: screen.name, steps: screen.steps, caption: plan.caption(of: screen))
            }
        }
        let own = (moved.deviceScreens ?? []).filter { moved.ownScreenDisplays.contains($0.displayType) }
        moved.deviceScreens = own.isEmpty ? nil : own
        let leftOut = (plan.leftOutDevices ?? []).filter(devices.contains)
        moved.leftOutDevices = leftOut.isEmpty ? nil : leftOut
        // The header, search artwork and App Preview are iPhone's and iPad's.
        moved.extras = nil
        moved.runChoice.makesScreenshots = true
        moved.runChoice.previewDisplays = nil
        return moved
    }

    /// Apple Watch's screens the document names, for an app only for Apple
    /// Watch: its set has no iPhone slots to start from.
    static func watchScreens(from document: ScreenshotsDocument?) -> [AutopilotScreen] {
        (document?.screens(on: .watch) ?? []).enumerated().map { index, screen in
            AutopilotScreen(id: "watch-\(AutopilotScreen.identifier(for: screen.name))-\(index + 1)", name: screen.name)
        }
    }
}
