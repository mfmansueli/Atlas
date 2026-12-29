//
//  NextUpTopic.swift
//  Atlas
//

import Foundation

/// What a "Needs you" line and a Next up item can both say about an app.
/// The menu bar's menu lists each once: a line whose topic is in the app's
/// Next up stays out of "Needs you".
enum NextUpTopic: CaseIterable, Hashable, Sendable {
    /// A version that can't be submitted yet.
    case blocker
    case reviewReplies
    case findings
    case suggestions

    /// Whether the Next up item `entryID` is about this.
    func covers(entryID: String) -> Bool {
        switch self {
        case .blocker: entryID.hasPrefix("blocker.")
        case .reviewReplies: entryID == "reviews.replies"
        case .findings: entryID.hasPrefix("finding.")
        case .suggestions: entryID.hasPrefix("suggestions.") || entryID.hasPrefix("section.")
        }
    }
}
