//
//  GrowPlanCard.swift
//  Atlas
//

import SwiftUI

/// The grow plan on Overview, above Next up (README-DS §18.5, board 99): an
/// aiSurface card headed by sparkles and “Grow plan” with its summary
/// line. While the assistant works it counts its four units (§7 Working);
/// when the run stops early it says why in amber with Try Again (AI); once
/// the plan arrives it lists up to five `PlanStep`s by impact and ends with
/// the safety line and Dismiss Plan · Accept Plan. Accepting puts steps in
/// Next up; nothing is sent.
struct GrowPlanCard: View {
    let appName: String
    let plan: GrowPlan?
    let state: GrowPlanRunState
    /// What each accepted step waits on, by step id.
    var follows: [GrowPlanStep.ID: GrowPlanStepFollow] = [:]
    let actions: GrowPlanCardActions

    @State private var showsDetails = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            header
            switch state {
            case let .running(progress):
                LoopRunProgressView(headline: progress.current.working, progress: progress.progress, units: progress.units)
                    .accessibilityLabel(Text(runLabel(progress)))
            case let .failed(failure):
                failed(failure)
            case .arrived:
                if let plan { steps(plan) }
            case .empty:
                empty
            }
        }
        .padding(Spacing.large)
        .frame(maxWidth: .infinity, alignment: .leading)
        .suggestionSurface(
            isSettling: !isPlanShown, arrivalKey: plan?.id ?? "growPlan", arrivedAt: plan?.createdAt, cornerRadius: Radius.card
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(plan.map(\.accessibilityLabel) ?? String(localized: "Grow plan", comment: "kind:card-title")))
        .accessibilityIdentifier("growPlan.card")
    }

    private var isPlanShown: Bool {
        state == .arrived && plan != nil
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.xSmall) {
            Image(systemName: "sparkles")
                .foregroundStyle(Palette.ai)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                FlowLayout(spacing: Spacing.xSmall) {
                    Text(String(localized: "Grow plan", comment: "kind:card-title"))
                        .atlasTextStyle(.headline)
                    if isPlanShown, plan?.isPartlyDecided == false {
                        Pill(text: String(localized: "Suggested", comment: "kind:pill · a grow plan from the assistant"), style: .machineTranslated)
                    }
                }
                if let subtitle {
                    Text(subtitle)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("growPlan.summary")
                }
            }
        }
    }

    private var subtitle: String? {
        switch state {
        case .running:
            String(localized: "Claude Code is making a plan for \(appName)", comment: "kind:status · a grow plan's run")
        case .arrived:
            plan?.summary
        case .empty:
            String(
                localized: "Up to 5 steps by impact, each with what to expect and a day to check.",
                comment: "kind:description · the grow plan card before its first plan"
            )
        case .failed:
            nil
        }
    }

    private var empty: some View {
        HStack {
            Spacer()
            startButton(String(localized: "Make a Grow Plan", comment: "kind:button · AI, secondary"))
        }
    }

    private func failed(_ failure: GrowPlanRunFailure) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Banner(kind: .warning, title: GrowPlanRunFailure.title, message: failure.reason) {
                startButton(String(localized: "Try Again", comment: "kind:button · AI, secondary"))
            }
            .aiFailureArrival(key: failure.reason)
            .accessibilityIdentifier("growPlan.failed")
            if let detail = failure.detail {
                DisclosureGroup(String(localized: "Show Details", comment: "kind:button · a failed grow plan"), isExpanded: $showsDetails) {
                    Text(detail)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .atlasTextStyle(.callout)
            }
        }
    }

    private func steps(_ plan: GrowPlan) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(plan.steps.enumerated()), id: \.element.id) { index, step in
                if index > 0 { Divider() }
                GrowPlanStepRow(step: step, checkOn: plan.checkOn, follow: follows[step.id]) { action in
                    actions.step(step, action)
                }
            }
            Divider()
            footer(plan)
                .padding(.top, Spacing.medium)
        }
    }

    private func footer(_ plan: GrowPlan) -> some View {
        HStack(spacing: Spacing.small) {
            Text(plan.isPartlyDecided ? resultsLine(plan) : safetyLine)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("growPlan.safety")
            if !plan.isPartlyDecided {
                Button(String(localized: "Dismiss Plan", comment: "kind:button · Secondary")) { actions.dismissPlan() }
                    .secondaryButton()
                    .accessibilityIdentifier("growPlan.dismissPlan")
                Button(String(localized: "Accept Plan", comment: "kind:button · Primary")) { actions.acceptPlan() }
                    .primaryButton()
                    .accessibilityIdentifier("growPlan.acceptPlan")
            }
        }
    }

    private var safetyLine: String {
        String(localized: "Accepting adds each step to Next up. Nothing is sent yet.", comment: "kind:safety-line · a grow plan")
    }

    private func resultsLine(_ plan: GrowPlan) -> String {
        String(
            localized: "On \(GrowPlan.dayText(plan.checkOn)), Results reads each step and says what worked.",
            comment: "kind:safety-line · a grow plan once decided"
        )
    }

    private func startButton(_ title: String) -> some View {
        Button { actions.start() } label: {
            AIStartLabel(title)
        }
        .buttonStyle(.bordered)
        .accessibilityIdentifier("growPlan.start")
    }

    private func runLabel(_ progress: GrowPlanRunProgress) -> String {
        String(
            localized: "Making a grow plan, step \(progress.current.rawValue + 1) of \(GrowPlanRunProgress.Unit.allCases.count)",
            comment: "kind:accessibility-label · a grow plan's run"
        )
    }
}
