//
//  MCPAppTagCheck.swift
//  Atlas
//

import Foundation

/// What no assistant may suggest about a tag: hiding the last one shown,
/// alone or together with what already waits, and hiding or showing one for
/// how it performs, since Apple gives no such data.
struct MCPAppTagCheck {
    let table: AppTagsTable
    /// Every suggestion for a tag that's still open, from anyone.
    let open: [FieldSuggestion]

    /// Why the item is refused; nil when it's fine.
    func refusal(_ name: String, to value: String, item: MCPSuggestionItem) -> String? {
        if value == AppInformationSuggestionSlot.hidden, hidesAll(with: name) { return lastTag(name) }
        let reason = [item.reason, item.layers?.details].compactMap(\.self).joined(separator: " ")
        guard Self.isAboutPerformance(reason, tag: name) else { return nil }
        return String(localized: """
        There’s no data on how a tag performs. Say what the app does or doesn’t do that the tag promises, with evidence from the project.
        """, comment: "kind:other · for the assistant")
    }

    /// Whether a tag can be suggested to be hidden now.
    func canHide(_ name: String) -> Bool {
        table.row(named: name)?.isShown == true && !hidesAll(with: name)
    }

    private func hidesAll(with name: String) -> Bool {
        var hiding = Set(open.filter { $0.value == AppInformationSuggestionSlot.hidden }.map { $0.target.field.lowercased() })
        hiding.insert(name.lowercased())
        return table.shown.allSatisfy { hiding.contains($0.name.lowercased()) }
    }

    private func lastTag(_ name: String) -> String {
        String(localized: """
        \(name) would be the last tag shown, counting what already waits, so it stays: with no tags the app can be harder to find.
        """, comment: "kind:other · for the assistant")
    }

    // MARK: - Reasons about performance

    /// Words that only make sense with numbers Apple doesn't give. The tag's
    /// own name doesn't count: "Performance Tracking" is a tag too.
    static func isAboutPerformance(_ reason: String, tag: String) -> Bool {
        let text = reason.replacingOccurrences(of: tag, with: " ", options: .caseInsensitive)
        return patterns.contains { text.range(of: $0, options: [.regularExpression, .caseInsensitive]) != nil }
    }

    private static let patterns = [
        #"\b(under|out)?perform(s|ed|ing|ance)?\b"#,
        #"\bimpressions?\b"#,
        #"\bconver(t|ts|ting|sion|sions)\b"#,
        #"\brank(s|ed|ing|ings)?\b"#,
        #"\btraffic\b"#,
        #"\bpopular(ity)?\b"#,
        #"\b(click-?through|ctr)\b"#,
        #"\b(more|fewer|less|few|low|lower|bring|brings|drive|drives|get|gets|\d+%?)\s+(\w+\s+)?(downloads|installs|visits|taps|views|searches)\b"#,
    ]
}
