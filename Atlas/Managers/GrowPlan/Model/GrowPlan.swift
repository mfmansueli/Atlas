//
//  GrowPlan.swift
//  Atlas
//

import Foundation

/// An app's grow plan (README-DS §18.5, board 99): up to five steps from
/// the assistant, ordered by impact, each with what to expect, and one day
/// when Results reads them all (“check on 20 Dec”).
struct GrowPlan: Identifiable, Codable, Hashable, Sendable {
    /// The most steps a plan has.
    static let stepLimit = 5

    var id: String
    var appID: StoreApp.ID
    /// Who wrote it: “Claude Code”.
    var client: String
    var createdAt: Date
    /// The one day Results reads every step.
    var checkOn: Date
    /// By impact, then the assistant's order.
    var steps: [GrowPlanStep]
    /// Dismiss Plan: the card goes until the next plan.
    var isDismissed = false

    func count(_ decision: GrowPlanDecision) -> Int {
        steps.count { $0.decision == decision }
    }

    /// Every step was decided: nothing waits for Accept.
    var isDecided: Bool { count(.suggested) == 0 }

    /// Some step was decided, and some wasn't yet, or all were.
    var isPartlyDecided: Bool { count(.suggested) < steps.count }

    /// The steps in Next up: accepted ones and the ones done, in order.
    var acceptedSteps: [GrowPlanStep] {
        steps.filter { $0.decision == .accepted || $0.decision == .done }
    }

    /// “5 steps by impact · from Claude Code, Nov 28 · check on 20 Dec”,
    /// or once decided “2 of 5 accepted · 1 done · 1 dismissed · check on
    /// 20 Dec”.
    var summary: String {
        let check = String(localized: "check on \(Self.dayText(checkOn))", comment: "kind:section-summary · a grow plan's check-on day")
        guard isPartlyDecided else {
            let made = String(
                localized: "\(steps.count) steps by impact · from \(client.inSentence), \(Self.dayText(createdAt))",
                comment: "kind:section-summary · a grow plan that just arrived"
            )
            return "\(made) · \(check)"
        }
        var parts = [String(localized: "\(count(.accepted)) of \(steps.count) accepted", comment: "kind:section-summary · a grow plan's steps")]
        if count(.done) > 0 { parts.append(String(localized: "\(count(.done)) done", comment: "kind:section-summary · a grow plan's steps")) }
        if count(.dismissed) > 0 {
            parts.append(String(localized: "\(count(.dismissed)) dismissed", comment: "kind:section-summary · a grow plan's steps"))
        }
        return (parts + [check]).joined(separator: " · ")
    }

    /// VoiceOver: “Grow plan from Claude Code, 5 steps”.
    var accessibilityLabel: String {
        String(localized: "Grow plan from \(client.inSentence), \(steps.count) steps", comment: "kind:accessibility-label")
    }

    /// “Nov 28”, “Dec 20”.
    static func dayText(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day())
    }
}
