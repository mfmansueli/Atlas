//
//  ScreenshotsMakeScreenshotsButton.swift
//  Atlas
//

import SwiftUI

/// Make Screenshots… from inside the page (board 93A/94): the AI start
/// button (secondary, sparkles, purple label), the same request as the
/// Autopilot bar's chip. It opens Screenshots with the
/// `.autopilot(.makeScreenshots)` intent through the workspace navigator,
/// behind the action's paywall on Free (`ProGate`), as the bar's
/// `AppWorkspaceView.runAutopilot` does.
struct ScreenshotsMakeScreenshotsButton: View {
    let appID: StoreApp.ID

    @Environment(WorkspaceNavigator.self) private var navigator: WorkspaceNavigator?
    @Environment(ProGate.self) private var pro: ProGate?

    var body: some View {
        Button(action: make) {
            AIStartLabel(Self.title)
        }
        .buttonStyle(.bordered)
        .help(String(
            localized: "Autopilot captures the app on each device and writes the captions, in every language",
            comment: "kind:tooltip · Make Screenshots…"
        ))
        .accessibilityIdentifier("screenshots.makeScreenshots")
    }

    static var title: String {
        String(localized: "Make Screenshots…", comment: "kind:button · starts Screenshot Autopilot")
    }

    private func make() {
        let action = WorkspaceAutopilotAction.makeScreenshots
        let navigator = navigator
        let appID = appID
        let open: () -> Void = { navigator?.open(.screenshots, intent: .autopilot(action), appID: appID) }
        if let paywall = action.paywall {
            pro.require(paywall, then: open)
        } else {
            open()
        }
    }
}
