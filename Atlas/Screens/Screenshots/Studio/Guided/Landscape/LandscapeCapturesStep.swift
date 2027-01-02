//
//  LandscapeCapturesStep.swift
//  Atlas
//

import SwiftUI

/// The screens the assistant captures, where the run stops, and what this
/// Mac needs.
struct LandscapeCapturesStep: View {
    @Bindable var studio: ScreenshotStudioModel
    let run: AutopilotRun
    let assistant: String?
    @Environment(ClaudeCodeLauncher.self) private var launcher: ClaudeCodeLauncher?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.large) {
                let proposals = studio.planProposals
                if proposals.isWaiting {
                    AutopilotPlanChangesCard(studio: studio, run: run, proposals: proposals)
                }
                if !run.skipsCapture {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Screens", comment: "kind:section-title · the screens a run captures").atlasTextStyle(.headline)
                            .accessibilityAddTraits(.isHeader)
                        GuidedScreensFold(studio: studio, run: run, client: run.clientName(assistant: assistant))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .modifier(GuidedSelectableCard())
                }
                GuidedStopsCard(studio: studio, run: run, assistant: assistant)
                if let simulators = launcher?.simulators, GuidedMacCheck.applies(to: run) {
                    GuidedThisMacCard(studio: studio, run: run, simulators: simulators)
                }
            }
            .padding(.horizontal, Spacing.xLarge)
            .padding(.bottom, Spacing.xLarge)
        }
        // Make waits until the simulator is known.
        .task {
            if let simulators = launcher?.simulators, simulators.inventory == nil { await simulators.check() }
        }
    }
}
