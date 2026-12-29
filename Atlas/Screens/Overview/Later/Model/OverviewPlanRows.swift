//
//  OverviewPlanRows.swift
//  Atlas
//

import Foundation

/// The grow plan's steps as rows of the lower list: a number for the
/// order, a clock while Xcode has it, a checkmark once it's done.
struct OverviewPlanRows {
    var plan: GrowPlan
    var follows: [GrowPlanStep.ID: GrowPlanStepFollow] = [:]

    /// What blocks App Review is in the version card, and what the person
    /// set aside is gone.
    private var steps: [GrowPlanStep] {
        plan.steps.filter { $0.decision != .dismissed && $0.impact != .blocksReview }.sorted { $0.order < $1.order }
    }

    var rows: [OverviewRowContent] {
        steps.enumerated().map { index, step in row(step, number: index + 1) }
    }

    /// "5 steps, most useful first · Atlas checks how it went on Dec 20",
    /// "1 of 4 done · 1 in Xcode · …".
    var subtitle: String {
        let steps = steps
        let check = String(
            localized: "Atlas checks how it went on \(GrowPlan.dayText(plan.checkOn))", comment: "kind:section-summary · the grow plan, after “5 steps · ”"
        )
        let done = steps.count { $0.decision == .done }
        let inXcode = steps.count { step in
            if case .inXcode = follows[step.id] { return true }
            return false
        }
        var parts: [String] = []
        if done > 0 {
            parts.append(String(localized: "\(done) of \(steps.count) done", comment: "kind:section-summary · the grow plan’s steps"))
        } else {
            parts.append(steps.count == 1
                ? String(localized: "1 step", comment: "kind:section-summary · the grow plan’s steps")
                : String(localized: "\(steps.count) steps, most useful first", comment: "kind:section-summary · the grow plan’s steps"))
        }
        if inXcode > 0 { parts.append(String(localized: "\(inXcode) in Xcode", comment: "kind:section-summary · the grow plan’s steps, waiting for a build")) }
        return (parts + [check]).joined(separator: " · ")
    }

    // MARK: - A step

    private func row(_ step: GrowPlanStep, number: Int) -> OverviewRowContent {
        if step.decision == .done {
            return .done(
                id: Self.rowID(step), title: step.title,
                line: String(localized: "Done · Atlas is checking how it goes", comment: "kind:status · a step of the grow plan")
            )
        }
        var row = OverviewRowContent(id: Self.rowID(step), tone: .ai, lead: .number(number), title: step.title, line: step.why)
        var detail = OverviewRowContent.Detail(
            why: step.details ?? step.gloss, next: next(step), source: OverviewRowSource(assistant: plan.client, howSure: step.confidence),
            actionTitle: openTitle(step), action: .planStep(step.id, .open), canPutOff: true
        )
        switch follows[step.id] {
        case .inXcode:
            row.tone = .accent
            row.line = String(localized: "In Xcode · waiting for a build", comment: "kind:status · a step of the grow plan")
            detail.why = step.why
            detail.next = follows[step.id]?.note
            detail.actionTitle = String(localized: "Show Changes", comment: "kind:button · a toast")
            detail.action = .planStep(step.id, .showChange)
            detail.canPutOff = false
        case .buildReady:
            row.line = follows[step.id]?.note
            detail.why = step.why
            detail.actionTitle = String(localized: "Show Changes", comment: "kind:button · a toast")
            detail.action = .planStep(step.id, .showChange)
            detail.canPutOff = false
        case .notPushed:
            row.line = String(localized: "Waiting in Review & Push", comment: "kind:status · a step of the grow plan")
            detail.why = step.why
            detail.actionTitle = String(localized: "Review…", comment: "kind:button · an open Overview row, opens Review & Push")
            detail.action = .effect(.reviewPush)
            detail.canPutOff = false
        case nil:
            if step.area == .app {
                detail.actionTitle = String(localized: "Change the App…", comment: "kind:button · AI, secondary")
                detail.action = .planStep(step.id, .changeApp)
                detail.startsAssistant = true
            }
        }
        row.detail = detail
        return row
    }

    static func rowID(_ step: GrowPlanStep) -> OverviewRowContent.ID { "plan.\(step.id)" }

    /// The change in Claude Code's words, then what it should bring.
    private func next(_ step: GrowPlanStep) -> String {
        let expected = step.expectedLine(checkOn: plan.checkOn)
        guard step.area == .app else { return expected }
        return "\(FindingsNextUpSource.changeAppNext) \(expected)"
    }

    private func openTitle(_ step: GrowPlanStep) -> String {
        guard let section = step.area.section, section != .overview else {
            return String(localized: "Open", comment: "kind:button · a grow plan step")
        }
        return String(localized: "Open \(section.title)", comment: "kind:button · opens a section of the app, e.g. “Open Pricing”")
    }
}
