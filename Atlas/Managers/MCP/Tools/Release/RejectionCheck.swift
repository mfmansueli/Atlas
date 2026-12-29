//
//  RejectionCheck.swift
//  Atlas
//

import Foundation

/// Refuses fixes that don't fit the version card, with the reasons, so the
/// assistant writes them again.
enum RejectionCheck {
    /// The summary follows "Claude Code read Apple’s message: ".
    static let summaryCharacters = 90
    static let lineCharacters = 60

    static func problems(summary: String, fixes: [RejectionFix]) -> [String] {
        var problems: [String] = []
        if summary.isEmpty { problems.append("summary is empty: say why Apple rejected it, in one sentence.") }
        if summary.count > summaryCharacters { problems.append("summary is \(summary.count) characters; at most \(summaryCharacters).") }
        if fixes.isEmpty { problems.append("fixes is empty: send 1 to \(RejectionReport.fixLimit).") }
        if fixes.count > RejectionReport.fixLimit { problems.append("fixes has \(fixes.count); at most \(RejectionReport.fixLimit).") }
        problems += words(summary, at: "summary")
        for (index, fix) in fixes.enumerated() {
            let place = "fixes[\(index)]"
            if let refusal = AssistantTextLimits.titleRefusal(fix.title, field: "\(place).title") { problems.append(refusal) }
            if fix.line.isEmpty { problems.append("\(place).line is empty: say who does what, in a few words.") }
            if fix.line.count > lineCharacters { problems.append("\(place).line is \(fix.line.count) characters; at most \(lineCharacters).") }
            problems += words(fix.title, at: "\(place).title") + words(fix.line, at: "\(place).line")
        }
        return problems
    }

    private static func words(_ text: String, at place: String) -> [String] {
        var problems: [String] = []
        if text.contains("!") { problems.append("\(place) has “!”; Atlas never writes it. Rewrite it plainly.") }
        let words = Set(text.lowercased().split { !$0.isLetter }.map(String.init))
        if let banned = words.intersection(MCPPriceEvidence.bannedWords).sorted().first {
            problems.append("\(place) uses “\(banned)”; Atlas never writes it. Rewrite it without it.")
        }
        return problems
    }
}
