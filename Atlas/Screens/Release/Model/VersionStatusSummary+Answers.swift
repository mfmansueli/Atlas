//
//  VersionStatusSummary+Answers.swift
//  Atlas
//

import Foundation

// The sidebar's version card while answers stop the submission (board
// 97): the warn dot, "4 answers left" and Answer…, which opens Overview,
// where Next up's first item takes the person to the questions.
extension VersionStatusSummary {
    func waiting(onAnswers count: Int) -> VersionStatusSummary {
        var summary = self
        summary.text = count == 1
            ? String(localized: "1 answer left", comment: "kind:status · version card, answers that stop the submission")
            : String(localized: "\(count) answers left", comment: "kind:status · version card, answers that stop the submission")
        summary.tone = .warning
        summary.actionTitle = String(localized: "Answer…", comment: "kind:button · Next up")
        summary.opensSubmit = false
        return summary
    }
}
