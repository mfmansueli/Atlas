//
//  ReviewThemeCheck.swift
//  Atlas
//

import Foundation

/// What `propose_review_themes` checks in a group before Atlas shows it:
/// its review ids (each a review Atlas has, so the group's count is the
/// reviews it names) and its texts (the title's limits, the words Atlas
/// never writes, and App Review's rules for replies).
enum ReviewThemeCheck {
    /// Ids named in an error, at most.
    static let namedIDs = 5

    /// The ids as sent, each once, in their order.
    static func reviewIDs(_ value: JSONValue?) -> [String] {
        var seen: Set<String> = []
        return (value?.arrayValue ?? []).compactMap(\.stringValue)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && seen.insert($0).inserted }
    }

    /// Why the ids can't make the group: none sent, or some that aren't
    /// reviews Atlas has (named, so the assistant sends the right ones).
    static func idProblem(_ ids: [String], known: Set<String>) -> String? {
        guard !ids.isEmpty else { return "reviewIds is empty: list the reviews from get_reviews that the group is about." }
        let unknown = ids.filter { !known.contains($0) }
        guard !unknown.isEmpty else { return nil }
        let named = unknown.prefix(namedIDs).joined(separator: ", ")
        let more = unknown.count > namedIDs ? " and \(unknown.count - namedIDs) more" : ""
        return "\(unknown.count) of its \(ids.count) reviewIds aren't reviews from get_reviews (\(named)\(more)). "
            + "Send only get_reviews' ids, so the group counts the reviews it names."
    }

    /// What in the title and note breaks Atlas's rules: the title's words
    /// and characters, "!" and the words Atlas never writes (README-DS §9).
    static func problems(title: String, note: String) -> [String] {
        var problems: [String] = []
        if let refusal = AssistantTextLimits.titleRefusal(title, field: "title") { problems.append(refusal) }
        for (field, text) in [("title", title), ("note", note)] {
            if text.contains("!") { problems.append("\(field) has “!”; Atlas never writes it. Rewrite it plainly.") }
            let words = Set(text.lowercased().split { !$0.isLetter }.map(String.init))
            if let banned = words.intersection(MCPPriceEvidence.bannedWords).sorted().first {
                problems.append("\(field) uses “\(banned)”; Atlas never writes it. Rewrite it without it.")
            }
        }
        return problems
    }

    /// What App Review refuses in the group's messages (marketing, prices,
    /// placeholders), the way `propose_review_replies` checks a reply.
    static func problems(replies: [ReviewThemeReply]) -> [String] {
        replies.compactMap { reply in
            let issues = StoreTextGuidelineCheck.issues(in: reply.text, for: .reviewReply)
            return issues.isEmpty ? nil : "The \(reply.languageCode) reply: \(issues.assistantReason) Fix it and send the group again."
        }
    }
}
