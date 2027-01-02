//
//  AutopilotProblemCard.swift
//  Atlas
//

import SwiftUI

/// A screen the assistant couldn't reach — the same screen in several
/// languages and devices for one cause, or a whole device this Mac can't
/// run: what happened, the fix proposed, and the ways out. Only a fix
/// that's a command joins the plan when retried; a change to the project or
/// a step for the person is shown as what to do first. A device without a
/// simulator offers to install it, or to leave the device out. iPhone
/// Duo's simulator starts closed: Atlas opens it itself, restarts a
/// stuck one and tries its screens again once it's open (`DuoWatcher`,
/// watched by the capture stage), so the card says what it sees, and offers
/// only what lets it go on when Atlas can't: Accessibility, the
/// helper, or Device Hub.
struct AutopilotProblemCard: View {
    @Bindable var studio: ScreenshotStudioModel
    let run: AutopilotRun
    let group: AutopilotProblemGroup
    @Environment(ClaudeCodeLauncher.self) private var launcher: ClaudeCodeLauncher?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            Text(summary)
                .fixedSize(horizontal: false, vertical: true)
            if group.wasRefused, let command = group.refusedCommand {
                code(command, identifier: "autopilot.problem.refused")
            }
            if watchesDuo {
                duoStatus
            } else if let fault {
                // Atlas repairs it: no Terminal command to read.
                Text(repairText(fault))
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("autopilot.problem.repair")
            } else if let fix = group.proposedFix {
                if let fixLabel {
                    Text(fixLabel)
                        .font(.callout.weight(.medium))
                }
                code(fix, identifier: "autopilot.problem.fix")
            }
            if let progress = installProgress {
                HStack(spacing: Spacing.small) {
                    ProgressView().controlSize(.small)
                    Text(progress).font(.subheadline).foregroundStyle(Palette.label2)
                }
                .accessibilityIdentifier("autopilot.problem.progress")
            }
            if let duoHelper { duoHelperRow(duoHelper) }
            buttons
            if let note {
                Text(note)
                    .font(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier(group.wasRefused ? "autopilot.problem.refusedNote" : "autopilot.problem.note")
            }
        }
        .padding(Spacing.medium)
        .background(Palette.raised, in: RoundedRectangle(cornerRadius: Radius.banner, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.banner, style: .continuous).strokeBorder(Palette.errMark, lineWidth: 1))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("autopilot.problem")
        .task(id: group.id) {
            // A device-wide problem offers the fix this Mac needs.
            guard group.isDeviceWide, let simulators, simulators.inventory == nil else { return }
            await simulators.check()
        }
    }

    /// What Atlas sees of iPhone Duo, in place of the assistant's
    /// fix: Atlas opens it and restarts a stuck one itself.
    private var duoStatus: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            if duo?.isWorking == true { ProgressView().controlSize(.small) }
            Text(duoText)
                .font(.callout.weight(.medium))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("autopilot.problem.duo")
        }
    }

    /// Why to save the helper, on a line of its own: Atlas can't see
    /// the Duo without it.
    private func duoHelperRow(_ state: DuoState) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            Text(state.summary)
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("autopilot.problem.duoHelperNote")
            Spacer(minLength: 0)
            Button(state == .noHelper ? "Install the Helper…" : "Save the Helper Again…") { studio.installHelperAndCheck() }
                .controlSize(.regular)
                .fixedSize()
                .accessibilityIdentifier("autopilot.problem.duoHelper")
        }
    }

    /// The Duo's state when the helper can't look at it, or open it, yet.
    private var duoHelper: DuoState? {
        duo == .oldHelper || duo == .noHelper || duo == .helperCantOpen ? duo : nil
    }

    private var duoText: String {
        switch duo {
        case .closed?, .opening?, .spinner?, .notRunning?, .starting?:
            (duo?.summary ?? "") + " " + String(localized: "Once it’s open, the run captures it by itself.")
        case .helperCantOpen?:
            // The helper's row says why.
            String(localized: "iPhone Duo is closed.")
        case .open?:
            String(localized: "iPhone Duo is open, so something else stopped it: retry, or leave it out.")
        default:
            duo?.summary ?? ""
        }
    }

    private var buttons: some View {
        HStack(spacing: Spacing.small) {
            if opensInDeviceHub {
                if duo == .needsAccessibility {
                    Button("Open Accessibility Settings") { AccessibilitySettings.open() }
                        .buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("autopilot.problem.accessibility")
                }
                // Only when Atlas can't open it itself.
                if DeviceHub.url != nil, !watchesDuo || duo?.waitsForPerson == true {
                    Button("Open in Device Hub") { DeviceHub.open(udid: duoUDID) }
                        .buttonStyle(.borderedProminent)
                        .tint(duo == .needsAccessibility ? Palette.label2 : nil)
                        .accessibilityIdentifier("autopilot.problem.deviceHub")
                }
            } else if fault != nil, let simulators, simulators.hasHelper, simulators.repair.state != .needsHelper {
                Button("Fix It") {
                    Task { await studio.repairSimulators(on: simulators, asked: true) }
                }
                .buttonStyle(.borderedProminent)
                .disabled(simulators.repair.state.isWorking)
                .accessibilityIdentifier("autopilot.problem.fixIt")
            } else if fault != nil, simulators?.repair.state == .needsHelper {
                // The saved helper is from before it could repair.
                Button(simulators?.hasHelper == true ? "Save the Helper Again…" : "Install the Helper…") { studio.saveHelperAndRepair() }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("autopilot.problem.repairHelper")
            } else if group.isDeviceWide, !group.needsProjectChange, let helperTitle {
                Button(helperTitle) { studio.installHelperAndCheck() }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("autopilot.problem.helper")
            } else if let platform = simulatorStatus?.platformToInstall {
                Button("Install the \(platform) Simulator") { studio.installSimulator(for: group.displayType) }
                    .buttonStyle(.borderedProminent)
                    .disabled(simulators?.working != nil)
                    .accessibilityIdentifier("autopilot.problem.install")
            } else if case .canMake = simulatorStatus {
                Button("Make the Simulator") { studio.makeSimulator(for: group.displayType) }
                    .buttonStyle(.borderedProminent)
                    .disabled(simulators?.working != nil)
                    .accessibilityIdentifier("autopilot.problem.make")
            }
            Button(retryTitle) {
                studio.resolve(group, with: .retryWithFix)
            }
            .buttonStyle(.borderedProminent)
            .tint(simulatorStatus?.canCapture == false || isMakeable || opensInDeviceHub ? Palette.label2 : nil)
            .accessibilityIdentifier("autopilot.problem.retry")
            if otherLanguageCount > 0 {
                Button("Retry in Every Language") { studio.retryInEveryLanguage(group) }
                    .help(String(localized: "Also recaptures the \(otherLanguageCount) other languages already captured."))
                    .accessibilityIdentifier("autopilot.problem.retryEveryLanguage")
            }
            if canKeepCapture {
                Button(group.isSingle ? String(localized: "Keep the Capture") : String(localized: "Keep the Captures")) {
                    studio.resolve(group, with: .keptCapture)
                }
                .accessibilityIdentifier("autopilot.problem.keep")
            }
            if canUsePrimaryCapture {
                Button("Use the \(primaryName) Capture") { studio.resolve(group, with: .usePrimaryCapture) }
                    .accessibilityIdentifier("autopilot.problem.usePrimary")
            }
            if group.isSingle, !group.isDeviceWide {
                Button("Upload One by Hand…") { studio.uploadingProblem = group.first }
                    .accessibilityIdentifier("autopilot.problem.upload")
            }
            if group.isDeviceWide, canLeaveOut {
                Button("Leave \(group.displayType.shortTitle) Out") { studio.leaveOut(group.displayType) }
                    .accessibilityIdentifier("autopilot.problem.leaveOut")
            }
        }
        .buttonBorderShape(.capsule)
        .controlSize(.regular)
    }

    // MARK: - Text

    /// "Week, German on iPhone: …"; "Styles, 7 languages on iPhone and
    /// iPad: …"; "iPhone Duo: no screen can be captured. …".
    /// The headline in bold, then what happened and what waits.
    private var summary: AttributedString {
        var bold = AttributedString(headline)
        bold.inlinePresentationIntent = .stronglyEmphasized
        return bold + AttributedString("\(group.first.what) \(othersText)")
    }

    private var headline: String {
        if group.isDeviceWide { return String(localized: "\(group.displayType.title): no screen can be captured. ") }
        let place = String(localized: "\(screenName), \(languages) on \(devices)")
        if group.wasRefused { return String(localized: "\(place): a command wasn’t allowed. ") }
        return canKeepCapture
            ? String(localized: "\(place): captured, with a problem. ")
            : String(localized: "\(place): couldn’t reach the screen. ")
    }

    /// The simulator fault Atlas can repair, when the card is about
    /// one.
    private var fault: SimulatorFault? {
        studio.simulatorFault(of: group)
    }

    /// What's wrong in plain words, then where the repair stands.
    private func repairText(_ fault: SimulatorFault) -> String {
        let state = simulators?.repair.state ?? .idle
        let offer = fault == .audioService
            ? String(localized: "Atlas can restart it. macOS asks for your password once.")
            : String(localized: "Atlas can restart it.")
        return fault.summary + " " + (state.message ?? offer)
    }

    private var fixLabel: String? {
        if group.needsProjectChange { return String(localized: "What to change in the project:") }
        return group.fixIsCommand ? nil : String(localized: "What to do first:")
    }

    /// Only a command joins the plan.
    private var retryTitle: String {
        group.fixIsCommand ? String(localized: "Use the Fix and Retry") : String(localized: "Retry")
    }

    /// The run can go on without the device: not iPhone in an iPhone app,
    /// nor the only device of any other.
    private var canLeaveOut: Bool { !run.plan.mustPlan(group.displayType) }

    private var note: String? {
        if group.wasRefused {
            return String(localized: """
            Only xcodebuild, xcrun simctl and similar may run here. Change the project and retry, or allow it by continuing in Terminal.
            """)
        }
        if duo == .needsAccessibility {
            return String(localized: """
            Atlas uses it only to press Open in Device Hub, retrying every few seconds. Or leave iPhone Duo out to finish without it.
            """)
        }
        if duo?.waitsForPerson == true {
            let then = String(localized: "Once open, the run captures it. Or leave it out to finish without it.")
            return DeviceHub.openingSteps + " " + then
        }
        if watchesDuo {
            return String(localized: """
            Atlas opens iPhone Duo in Device Hub and restarts it when stuck. Or leave it out to finish without it.
            """)
        }
        if opensInDeviceHub {
            return DeviceHub.openingSteps + " " + DeviceHub.restartSteps + " "
                + String(localized: "Then retry; leaving it out finishes the run without it.")
        }
        // Bruma's UI tests didn't build for macOS: the device is fine, the
        // project isn't.
        if group.isDeviceWide, group.needsProjectChange, canLeaveOut {
            return String(localized: """
            Change the project, then retry; only Claude Code in Terminal can edit files. \
            Or leave \(group.displayType.shortTitle) out to finish without it.
            """)
        }
        if fault != nil, helperTitle == nil, simulators?.repair.state != .needsHelper {
            return String(localized: """
            Fix It restarts the simulator services and retries \(group.displayType.shortTitle). Or restart the Mac, then Retry.
            """)
        }
        if group.isDeviceWide, helperTitle != nil, canLeaveOut {
            return String(localized: "Save the helper; then Install appears here. Or leave the device out to finish without it.")
        }
        if group.isDeviceWide, !group.needsProjectChange, !canLeaveOut { return onlyDeviceNote }
        if group.isDeviceWide, canLeaveOut {
            return simulatorStatus?.platformToInstall != nil
                ? String(localized: """
                Install downloads it (several GB) with xcodebuild, makes \(group.displayType.deviceName), then retries. \
                Or leave it out to finish without it.
                """)
                : group.displayType == .mac
                ? String(localized: "Retry once the Mac app can be captured here, or leave it out to finish without it.")
                : String(localized: "Retry once this Mac can run the \(group.displayType.deviceName) simulator, or leave it out to finish without it.")
        }
        if group.needsProjectChange {
            return String(localized: "Change the project, then retry; only Claude Code in Terminal can edit files.")
        }
        guard group.proposedFix != nil else { return nil }
        if !group.fixIsCommand { return String(localized: "This step is yours, not a plan command. Do it, then retry.") }
        return String(localized: "Fix from \(run.clientName(assistant: nil)). Retrying adds it to the plan, so later runs don’t stop here.")
    }

    /// What gets a device the run can't leave out going again.
    private var onlyDeviceNote: String {
        let device = group.displayType
        if device == .mac {
            return String(
                localized: "Retry once the Mac app can be captured here.",
                comment: "kind:description · Autopilot, an app only for Mac can't be captured"
            )
        }
        if helperTitle != nil {
            return String(
                localized: "Save the helper; then Install appears here.",
                comment: "kind:description · Autopilot, the app's only device has no simulator"
            )
        }
        return simulatorStatus?.platformToInstall != nil
            ? String(
                localized: "Install downloads it (several GB) with xcodebuild, makes \(device.deviceName), then retries.",
                comment: "kind:description · Autopilot, the app's only device has no simulator; the placeholder is a device's name"
            )
            : String(
                localized: "Retry once this Mac can run the \(device.deviceName) simulator.",
                comment: "kind:description · Autopilot, the app's only device has no simulator; the placeholder is a device's name"
            )
    }

    private func code(_ text: String, identifier: String) -> some View {
        Text(text)
            .font(.system(.callout, design: .monospaced))
            .textSelection(.enabled)
            .padding(Spacing.small)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
            .accessibilityIdentifier(identifier)
    }

    // MARK: - Facts

    /// The sheet's environment has it from the first render.
    private var simulators: MacSimulators? { launcher?.simulators }

    /// This Mac's simulator for a device-wide problem.
    private var simulatorStatus: SimulatorStatus? {
        group.isDeviceWide ? simulators?.status(for: group.displayType) : nil
    }

    /// The helper to save before Atlas can install the simulator.
    private var helperTitle: String? {
        switch simulators?.state {
        case .noHelper: String(localized: "Install the Helper…")
        case .oldHelper: String(localized: "Save the Helper Again…")
        default: nil
        }
    }

    /// This Mac has the device's simulator, but it starts closed (iPhone
    /// Duo): Atlas opens it. Without a helper that can look at it,
    /// the assistant's fix stays, as it says whether to open it or restart
    /// it, and the person opens it in Device Hub.
    private var opensInDeviceHub: Bool {
        group.isDeviceWide && group.displayType.simulatorStartsClosed && simulatorStatus?.canCapture == true
    }

    /// iPhone Duo as Atlas last saw it, for its card.
    private var duo: DuoState? { opensInDeviceHub ? simulators?.duo.state : nil }

    /// Device Hub shows the Duo's own window, with its poses.
    private var duoUDID: String? { simulators?.inventory?.simulator(for: .iPhoneDuo)?.udid }

    /// Atlas sees the Duo, so its status replaces the assistant's
    /// fix.
    private var watchesDuo: Bool { duo?.isWatched == true }

    private var isMakeable: Bool {
        if case .canMake = simulatorStatus { return true }
        return false
    }

    /// `xcodebuild`'s progress while this device's simulator installs.
    private var installProgress: String? {
        guard group.isDeviceWide, let simulators, simulators.working == group.displayType else { return nil }
        return simulators.progress ?? String(localized: "Starting…")
    }

    /// Every one of these screens was captured before the problem was
    /// reported (MB Admin's portrait iPad capture): the person can keep it.
    private var canKeepCapture: Bool {
        !group.isDeviceWide && group.problems.allSatisfy { run.hasCapture(for: $0.target) }
    }

    /// Captures of the same screen in other languages that a change to the
    /// project would redo too; none for a command, which only this
    /// language's setup lacked.
    private var otherLanguageCount: Int {
        guard group.needsProjectChange, !group.isDeviceWide else { return 0 }
        return run.otherLanguageCount(of: group)
    }

    /// The primary language's captures of these screens are there to reuse.
    private var canUsePrimaryCapture: Bool {
        guard !group.isDeviceWide, !group.includes(locale: run.plan.primaryLocale) else { return false }
        return group.problems.allSatisfy { problem in
            let primary = AutopilotCaptureTarget(screenID: problem.target.screenID, displayType: problem.target.displayType, locale: run.plan.primaryLocale)
            return run.captures.contains { $0.target == primary }
        }
    }

    private var screenName: String { run.plan.screen(id: group.screenID)?.name ?? group.screenID }
    private var primaryName: String { Self.name(of: run.plan.primaryLocale) }

    /// "Korean", "Korean and German", or "7 languages".
    private var languages: String {
        let locales = group.locales
        guard locales.count > 3 else { return locales.map(Self.name).formatted(.list(type: .and)) }
        return String(localized: "\(locales.count) languages")
    }

    /// "iPhone Duo", "iPhone and iPad".
    private var devices: String { group.displayTypes.map(\.shortTitle).formatted(.list(type: .and)) }

    /// The captures that wait for the answer, besides the group's own.
    private var waiting: Int {
        let own = Set(group.problems.map(\.target))
        return run.heldTargets.count { $0.screenID == group.screenID && group.displayTypes.contains($0.displayType) && !own.contains($0) }
    }

    private var othersText: String {
        if group.isDeviceWide {
            return String(localized: "All its screens wait, in every language. Other devices keep going.")
        }
        let others = run.plan.screens.count - 1
        if waiting > 0 {
            return waiting == 1
                ? String(localized: "1 more capture waits for you. Other screens keep going.")
                : String(localized: "\(waiting) more captures wait for you. Other screens keep going.")
        }
        return others == 1 ? String(localized: "The other screen and languages keep going.") : String(localized: "The other \(others) screens and languages keep going.")
    }

    private static func name(of code: String) -> String {
        StoreLocaleCatalog.locale(code: code)?.shortName ?? code
    }
}
