//
//  LandscapeSetupFooter.swift
//  Atlas
//

import SwiftUI

/// Cancel or Back, and the sheet's one blue button: Continue, then Make 60
/// Screenshots, which starts the run.
struct LandscapeSetupFooter: View {
    @Bindable var studio: ScreenshotStudioModel
    let run: AutopilotRun
    let step: LandscapeSetupStep
    @Environment(ClaudeCodeLauncher.self) private var launcher: ClaudeCodeLauncher?
    @State private var isConfirmingCancel = false

    var body: some View {
        HStack(spacing: Spacing.small) {
            Text(note)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("autopilot.guided.footer.text")
            if let previous = step.previous {
                Button("Back") { studio.guided.setupStep = previous.guidedStep }
                    .accessibilityIdentifier("autopilot.guided.back")
            } else {
                Button("Cancel", action: cancel)
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("autopilot.guided.cancel")
            }
            if let next = step.next {
                Button("Continue") { studio.guided.setupStep = next.guidedStep }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(run.plan.makesNothing)
                    .accessibilityIdentifier("autopilot.guided.next")
            } else {
                Button(ScreenshotStudioModel.makeTitle(run.plan)) { studio.startGuided() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(run.plan.makesNothing || macWaits)
                    .help(macWaits ? Text(GuidedMacCheck.blockedHelp) : Text(verbatim: ""))
                    .accessibilityIdentifier("autopilot.guided.start")
            }
        }
        .controlSize(.large)
        .buttonBorderShape(.capsule)
        .padding(.horizontal, Spacing.xLarge)
        .padding(.vertical, Spacing.medium)
        .onExitCommand(perform: cancel)
        .confirmationDialog(Text("Discard this plan?"), isPresented: $isConfirmingCancel) {
            Button("Discard Plan", role: .destructive) { studio.cancelPlan() }
                .accessibilityIdentifier("autopilot.guided.cancel.confirm")
            Button("Keep Editing", role: .cancel) {}
                .accessibilityIdentifier("autopilot.guided.cancel.keep")
        } message: {
            Text("What you’ve chosen for this run won’t be kept.")
        }
    }

    private var check: GuidedMacCheck? {
        launcher.map { GuidedMacCheck(run: run, state: $0.simulators.state) }
    }

    private var macWaits: Bool { check?.blocksStart == true }

    private var note: String {
        switch step {
        case .make: ""
        case .captures: studio.makeEstimate(run)
        case .look: macWaits ? GuidedMacCheck.blockedHelp : studio.makeEstimate(run)
        }
    }

    /// Cancel, and Esc on any step: past the first one it asks, since the
    /// person has chosen something.
    private func cancel() {
        if step.guidedStep.asksBeforeCancelling { isConfirmingCancel = true } else { studio.cancelPlan() }
    }
}
