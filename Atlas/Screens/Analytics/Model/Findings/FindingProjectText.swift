//
//  FindingProjectText.swift
//  Atlas
//

import Foundation

/// A finding whose fix is in the app's own code, as Copy for the App's
/// Project puts it on the clipboard: what to change, why, the details and
/// how sure, to paste into a task or the assistant working in that code.
enum FindingProjectText {
    static func text(_ finding: AnalyticsFinding) -> String {
        var lines = [finding.title, finding.why]
        if let details = finding.details, !details.isEmpty { lines.append(details) }
        lines += finding.numbers.map { number in
            [number.label, number.value, number.note].compactMap(\.self).filter { !$0.isEmpty }.joined(separator: ": ")
        }
        lines.append(String(localized: "How sure: \(finding.sureness.word), \(finding.surenessDetail)", comment: "kind:other · copied finding"))
        return lines.joined(separator: "\n")
    }
}
