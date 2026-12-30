//
//  SubmitCaution.swift
//  Atlas
//

import Foundation

/// The list's one amber line, over the groups: what Apple may reject the
/// version for, and where it's listed. It never stops Submit.
struct SubmitCaution: Hashable, Sendable {
    var text: String
    var button: SubmitRow.Button

    /// "Apple may reject 1.4 for 4 things", only while the version goes.
    static func risks(_ facts: SubmitFacts) -> SubmitCaution? {
        guard facts.riskCount > 0, facts.isVersionGoing, let version = facts.version?.string else { return nil }
        return SubmitCaution(
            text: facts.riskCount == 1
                ? String(localized: "Apple may reject \(version) for 1 thing", comment: "kind:inline-warning · Submit sheet, 1.4")
                : String(localized: "Apple may reject \(version) for \(facts.riskCount) things", comment: "kind:inline-warning · Submit sheet, 1.4 for 4 things"),
            button: SubmitRow.Button(
                title: String(localized: "Show", comment: "kind:button · an open Overview row, opens where it’s fixed"), action: .showRisks, isLink: true
            )
        )
    }
}
