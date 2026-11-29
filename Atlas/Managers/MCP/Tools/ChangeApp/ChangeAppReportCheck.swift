//
//  ChangeAppReportCheck.swift
//  Atlas
//

import Foundation

/// What in a `report_app_change` call Atlas won't show (README-DS §9): a
/// summary or problem message over a why's length, “!” or the words Atlas
/// never writes, a change reported without its files, and a failure
/// without what failed.
enum ChangeAppReportCheck {
    static func problems(_ report: ChangeAppReport) -> [String] {
        var problems: [String] = []
        if report.status == .changed {
            if report.files.isEmpty { problems.append("files is empty: send the files git diff --numstat lists for the branch.") }
            if report.summary?.isEmpty ?? true { problems.append("summary is empty: say what the app does now, in one sentence.") }
            if report.built == false { problems.append("built is false: report status failed with the problem instead.") }
        } else if report.problem == nil, report.summary?.isEmpty ?? true {
            problems.append("problem is missing: send {file, line, message} for what failed.")
        }
        for (field, text) in [("summary", report.summary), ("problem.message", report.problem?.message)] {
            guard let text else { continue }
            if let refusal = AssistantTextLimits.whyRefusal(text, field: field, hasDetails: false) { problems.append(refusal) }
            if text.contains("!") { problems.append("\(field) has “!”; Atlas never writes it. Rewrite it plainly.") }
            let words = Set(text.lowercased().split { !$0.isLetter }.map(String.init))
            if let banned = words.intersection(MCPPriceEvidence.bannedWords).sorted().first {
                problems.append("\(field) uses “\(banned)”; Atlas never writes it. Rewrite it without it.")
            }
        }
        return problems
    }
}
