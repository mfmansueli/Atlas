//
//  LandscapeSetupView.swift
//  Atlas
//

import SwiftUI

/// Make Screenshots for a Mac or Apple Vision Pro app (README-DS §34):
/// What to Make, Captures and Look, with the sheet's one blue button in
/// its footer. Once it starts, Autopilot's own steps take over.
struct LandscapeSetupView: View {
    @Bindable var studio: ScreenshotStudioModel
    let run: AutopilotRun
    let display: ScreenshotDisplayType
    /// The connected assistant that can run Xcode.
    let assistant: String?
    @State private var window = SheetFit.window

    var body: some View {
        let step = LandscapeSetupStep(studio.guidedStep)
        let size = SheetFit.size(
            CGSize(width: step == .make ? Metrics.templateMakeWidth : Metrics.templateLookWidth, height: Metrics.templateCapturesHeight), in: window
        )
        VStack(spacing: 0) {
            header(step)
            switch step {
            case .make:
                LandscapeMakeStep(studio: studio, run: run, display: display, client: client)
                    .padding([.horizontal, .bottom], Spacing.xLarge)
            case .captures:
                LandscapeCapturesStep(studio: studio, run: run, assistant: assistant)
                    .frame(height: size.height - Metrics.templateCapturesChrome)
            case .look:
                LandscapeLookStep(studio: studio, display: display)
                    .padding([.horizontal, .bottom], Spacing.xLarge)
            }
            Divider()
            LandscapeSetupFooter(studio: studio, run: run, step: step)
        }
        .frame(width: size.width)
        .background(SheetParentSizeReader { _ in window = SheetFit.window })
        .task(id: studio.screenshots.document == nil) { studio.prepareLandscapeLook(on: display) }
        .task { await studio.loadHeaderColors() }
    }

    private var client: String { run.clientName(assistant: assistant) }

    private func header(_ step: LandscapeSetupStep) -> some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text("Make screenshots for \(display.shortTitle)", comment: "kind:sheet-title · Mac or Apple Vision Pro")
                    .atlasTextStyle(.title2)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("autopilot.guided.title")
                Text(subtitle(step))
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            LandscapeSetupSteps(current: step)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding([.horizontal, .top], Spacing.xLarge)
        .padding(.bottom, Spacing.large)
    }

    private func subtitle(_ step: LandscapeSetupStep) -> String {
        switch step {
        case .make where display == .mac:
            String(
                localized: "\(client) takes them from the app running on this Mac, and you approve each one.",
                comment: "kind:sheet-body · Make Screenshots for a Mac app; the assistant's name"
            )
        case .make:
            String(
                localized: "\(client) takes them in the Apple Vision Pro simulator, and you approve each one.",
                comment: "kind:sheet-body · Make Screenshots for an Apple Vision Pro app; the assistant's name"
            )
        case .captures:
            String(
                localized: "Check which screens \(client) captures, and where it stops for you.",
                comment: "kind:sheet-body · Make Screenshots, the Captures step; the assistant's name"
            )
        case .look:
            String(localized: "Choose how they look. You can change it later.", comment: "kind:sheet-body · Make Screenshots, the Look step")
        }
    }
}
