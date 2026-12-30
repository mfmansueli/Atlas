//
//  InAppEventResults.swift
//  Atlas
//

import Foundation

/// How an ended event did, from Apple's numbers.
struct InAppEventResults: Hashable, Sendable {
    var pageViews: Int
    /// Opens of the app from the event's page.
    var opens: Int
    /// First-time downloads from the event's page.
    var downloads: Int
    /// "From Apple’s App Analytics, Oct 31 – Nov 7."
    var note: String
    /// People who had the app before and got it again from the event's page.
    var redownloads = 0
    /// Times someone asked to be told when it starts.
    var reminders = 0
    /// Whether some of its days, or its small groups, aren't in the numbers.
    var isPartial = false
}
