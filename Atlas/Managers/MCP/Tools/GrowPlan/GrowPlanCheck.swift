//
//  GrowPlanCheck.swift
//  Atlas
//

import Foundation

/// What in a `propose_plan` call breaks Atlas's rules (README-DS §9,
/// §18.5), in words the assistant can act on: 1 to 5 steps, each titled in
/// at most 8 words with a why and an expected effect, no “!” and none of
/// the words Atlas never writes, no two steps alike, and one check-on day
/// between tomorrow and 90 days out. Every problem is listed, so one
/// rewrite fixes them all.
enum GrowPlanCheck {
    /// The furthest the check-on day may be.
    static let longestCheck = 90
    /// An expected effect fits one line: “about 1 in 10 start a trial”.
    static let expectedCharacters = 70
    /// A note under a step: at most a why's length.
    static var noteCharacters: Int { AssistantTextLimits.why }

    struct Draft: Equatable {
        var title: String
        var why: String
        var expected: String
        var change: String?
        var note: String?
    }

    static func problems(steps: [Draft], checkOn: Date, now: Date, calendar: Calendar = .current) -> [String] {
        var problems: [String] = []
        if steps.isEmpty { problems.append("steps is empty: send 1 to \(GrowPlan.stepLimit) steps.") }
        if steps.count > GrowPlan.stepLimit {
            problems.append("steps has \(steps.count) steps; at most \(GrowPlan.stepLimit). Keep the ones with the most impact.")
        }
        let today = calendar.startOfDay(for: now)
        let day = calendar.startOfDay(for: checkOn)
        let days = calendar.dateComponents([.day], from: today, to: day).day ?? 0
        if days < 1 { problems.append("checkOn is today or earlier; give a day after today, about 3 weeks out.") }
        if days > longestCheck { problems.append("checkOn is \(days) days out; at most \(longestCheck).") }
        var titles: Set<String> = []
        for (index, step) in steps.enumerated() {
            problems += self.problems(step, at: "steps[\(index)]")
            let folded = step.title.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            if !folded.isEmpty, !titles.insert(folded).inserted {
                problems.append("steps[\(index)].title repeats another step; send each step once.")
            }
        }
        return problems
    }

    static func problems(_ step: Draft, at place: String) -> [String] {
        var problems: [String] = []
        if let refusal = AssistantTextLimits.titleRefusal(step.title, field: "\(place).title") { problems.append(refusal) }
        if step.why.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            problems.append("\(place).why is empty: give the strongest evidence, with one number.")
        }
        let expected = step.expected.trimmingCharacters(in: .whitespacesAndNewlines)
        if expected.isEmpty { problems.append("\(place).expected is empty: say what to see by the check-on day.") }
        if expected.count > expectedCharacters {
            problems.append("\(place).expected is \(expected.count) characters; at most \(expectedCharacters).")
        }
        if expected.lowercased().hasPrefix("expected") {
            problems.append("\(place).expected starts with “Expected”; Atlas adds it. Send only the effect.")
        }
        if let change = step.change, let refusal = AssistantTextLimits.whyRefusal(change, field: "\(place).change") {
            problems.append(refusal)
        }
        if let note = step.note, note.count > noteCharacters {
            problems.append("\(place).note is \(note.count) characters; at most \(noteCharacters).")
        }
        return problems + wordProblems(step, at: place)
    }

    /// “!” and the words Atlas never writes, in any of the step's texts.
    static func wordProblems(_ step: Draft, at place: String) -> [String] {
        var problems: [String] = []
        let texts = [("title", step.title), ("why", step.why), ("expected", step.expected), ("change", step.change), ("note", step.note)]
        for (field, text) in texts {
            guard let text else { continue }
            if text.contains("!") { problems.append("\(place).\(field) has “!”; Atlas never writes it. Rewrite it plainly.") }
            let words = Set(text.lowercased().split { !$0.isLetter }.map(String.init))
            if let banned = words.intersection(MCPPriceEvidence.bannedWords).sorted().first {
                problems.append("\(place).\(field) uses “\(banned)”; Atlas never writes it. Rewrite it without it.")
            }
        }
        return problems
    }
}
