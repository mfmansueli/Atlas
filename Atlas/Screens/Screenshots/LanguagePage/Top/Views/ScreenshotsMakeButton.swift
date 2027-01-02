//
//  ScreenshotsMakeButton.swift
//  Atlas
//

import SwiftUI

/// Make Screenshots… (Make Artwork… on Header and Search) in Screenshots'
/// row (board 93A): starting AI from inside a page, so secondary with
/// sparkles and a purple name (README-DS §4). It sends the Autopilot bar's
/// own request: Pro's paywall on Free, then the section's
/// `WorkspaceIntent.autopilot`, which opens the guided run.
struct ScreenshotsMakeButton: View {
    @Bindable var viewModel: ScreenshotsViewModel
    /// False under 940 pt: the sparkles alone.
    let showsName: Bool
    /// The row's button by default; the empty-device banner passes its own.
    var identifier = "screenshots.page.make"
    /// Another name for it: the Captures page's Capture with Claude Code….
    var name: String?

    /// Nil in previews and scenes without the main window.
    @Environment(WorkspaceNavigator.self) private var navigator: WorkspaceNavigator?
    /// Nil in previews and scenes without the app's gate.
    @Environment(ProGate.self) private var pro: ProGate?

    var body: some View {
        let kind = viewModel.pageKind
        let title = name ?? ScreenshotsMakeRequest.title(for: kind)
        let tooltip = ScreenshotsMakeRequest.tooltip(for: kind)
        Button {
            make(kind)
        } label: {
            if showsName {
                AIStartLabel(title)
            } else {
                AIStartLabel(title)
                    .labelStyle(.iconOnly)
            }
        }
        .secondaryButton()
        .fixedSize()
        .help(showsName ? tooltip : "\(title)\n\(tooltip)")
        .accessibilityLabel(Text(title))
        .accessibilityHint(Text(tooltip))
        .accessibilityIdentifier(identifier)
    }

    /// As the Autopilot bar's chip: `AppWorkspaceView.runAutopilot`.
    private func make(_ kind: ScreenshotsKind) {
        let action = ScreenshotsMakeRequest.action(for: kind)
        let appID = viewModel.app.id
        let open = { [navigator] in
            if let section = action.section { navigator?.open(section, intent: .autopilot(action), appID: appID) }
        }
        if let paywall = action.paywall {
            pro.require(paywall, then: open)
        } else {
            open()
        }
    }
}
