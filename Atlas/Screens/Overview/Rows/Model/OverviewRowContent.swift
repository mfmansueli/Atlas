//
//  OverviewRowContent.swift
//  Atlas
//

import Foundation

/// One row of the Overview: a lead, what to do and one line. Never a pill,
/// a meter or a button: it opens in place, or goes to the section it
/// belongs to (README-DS §19).
struct OverviewRowContent: Identifiable, Hashable, Sendable {
    enum Lead: Hashable, Sendable {
        case symbol(String)
        /// A grow plan step's place.
        case number(Int)
    }

    /// What shows under the row once it's open.
    struct Detail: Hashable, Sendable {
        var why: String?
        /// What happens after the action.
        var next: String?
        /// Every language a grouped decision covers.
        var more: String?
        /// Apple's own codes and words, folded under Details.
        var details: String?
        var source: OverviewRowSource?
        var actionTitle: String?
        var action: OverviewRowAction?
        /// The action hands work to the assistant: sparkles and a purple
        /// label.
        var startsAssistant = false
        /// "Not Now" puts it off. Never on what Apple needs; on a risk only
        /// when Atlas can't fix it here, so a false alarm doesn't stay.
        var canPutOff = false
    }

    var id: String
    var tone: NextUpLeadTone
    var lead: Lead
    var title: String
    var line: String?
    /// Nil when the row goes somewhere else, or is done.
    var detail: Detail?
    /// Where a row without a detail goes.
    var action: OverviewRowAction?

    /// Neither opens nor goes anywhere: something already done.
    var isStatic: Bool { detail == nil && action == nil }

    /// "Age Rating. 3 questions, new from Apple this fall", for VoiceOver.
    var accessibilityText: String {
        let head = [title, line].compactMap(\.self).joined(separator: ". ")
        guard tone == .ok else { return head }
        return String(localized: "\(head). Done", comment: "kind:accessibility-label · an Overview row that needs nothing more")
    }

    /// The row once what it asked for is done: a green checkmark, and
    /// nothing to open.
    static func done(id: String, title: String, line: String?) -> OverviewRowContent {
        OverviewRowContent(id: id, tone: .ok, lead: .symbol("checkmark"), title: title, line: line)
    }
}
