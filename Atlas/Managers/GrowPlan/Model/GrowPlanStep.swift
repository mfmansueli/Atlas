//
//  GrowPlanStep.swift
//  Atlas
//

import Foundation

/// One step of a grow plan (README-DS §18.5): what to do (≤ 8 words), why
/// (one sentence, one number), what to expect by the plan's check-on day,
/// how much it matters and where it's done. Accepting it puts it in Next
/// up; nothing is sent to Apple.
struct GrowPlanStep: Identifiable, Codable, Hashable, Sendable {
    var id: String
    /// 1 first, after sorting by impact.
    var order: Int
    var title: String
    var why: String
    /// “about 1 in 10 start a trial”, without “Expected:”.
    var expected: String
    var impact: GrowPlanImpact
    var area: GrowPlanArea
    /// For the app's code: what changes, in one sentence (the Change row
    /// of Change the App…).
    var change: String?
    /// A short line under the step, e.g. what it replaces.
    var note: String?
    /// Details, how sure and MEANS, as the assistant sent them.
    var layers: SuggestionLayers?
    var decision: GrowPlanDecision = .suggested
    var decidedAt: Date?

    var confidence: HowSure? { layers?.confidence }
    var gloss: String? { layers?.gloss }
    var details: String? { layers?.details }

    /// “Expected: about 1 in 10 start a trial · check on 20 Dec”.
    func expectedLine(checkOn: Date) -> String {
        String(
            localized: "Expected: \(expected) · check on \(GrowPlan.dayText(checkOn))",
            comment: "kind:hint · a grow plan step's expected effect and the plan's check-on day"
        )
    }
}
