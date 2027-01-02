//
//  LandscapeMakeStep.swift
//  Atlas
//

import SwiftUI

/// What to Make for an app with one thing to make: its screenshots, with
/// how many, their size and their languages.
struct LandscapeMakeStep: View {
    @Bindable var studio: ScreenshotStudioModel
    let run: AutopilotRun
    let display: ScreenshotDisplayType
    let client: String
    @State private var choosesLanguages = false

    var body: some View {
        OneThing(title: String(localized: "Screenshots")) {
            let shot = studio.screenshots.lookShot(nil, on: display, palette: nil)
                ?? studio.screenshots.lookShot(.above, on: display, palette: studio.headerColors)
            TemplateShotImage(
                queue: studio.renderQueue, shot: shot, cornerRadius: Radius.card, aspect: LandscapeTemplateCard.aspect(of: display)
            )
            .overlay {
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Palette.separator, lineWidth: 0.5)
            }
            .overlay(alignment: .bottomTrailing) {
                if shot?.isExample == true {
                    TemplateExamplePill()
                        .background(Palette.raised, in: Capsule())
                        .padding(Spacing.small)
                }
            }
        } rows: {
            OneThingRow(
                label: String(localized: "How many", comment: "kind:field-label · how many screenshots to make"),
                value: studio.screenCountText(plan, client: client),
                changeLabel: String(localized: "Change how many", comment: "kind:accessibility-label"),
                identifier: "autopilot.landscape.count", onChange: changeScreens
            )
            OneThingRow(
                label: String(localized: "Size", comment: "kind:field-label · the screenshots' size in pixels"),
                value: studio.family.mainDevice.spec.mainSizeTitle, identifier: "autopilot.landscape.size"
            )
            OneThingRow(
                label: String(localized: "Languages"), value: ScreenshotStudioModel.languagesText(plan.localeCodes),
                changeLabel: String(localized: "Change languages", comment: "kind:accessibility-label"),
                identifier: "autopilot.landscape.languages",
                onChange: plan.availableLocaleCodes.count > 1 ? { choosesLanguages = true } : nil
            )
            .popover(isPresented: $choosesLanguages, arrowEdge: .bottom) {
                LandscapeLanguagesPopover(studio: studio)
            }
        }
    }

    private var plan: AutopilotPlan { run.plan }

    /// The screens are chosen in Captures.
    private func changeScreens() {
        studio.guided.showsScreens = true
        studio.guided.setupStep = .plan
    }
}
