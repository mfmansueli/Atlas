//
//  InAppEventResultsGap.swift
//  Atlas
//

import Foundation

/// Why an ended event has no numbers here.
enum InAppEventResultsGap: Hashable, Sendable {
    /// The app has no App Analytics reports in Atlas.
    case noReports
    /// The event's days aren't in Apple's reports yet.
    case arriving
    /// The event's days are older than what Atlas read, or their files are gone.
    case notKept
    /// Another event ran on every one of its days, and Apple named neither.
    case overlaps(String)

    var text: String {
        switch self {
        case .noReports:
            String(
                localized: "Apple counts an event’s page views, opens and downloads. Turn on Analytics for this app to see them here.",
                comment: "kind:description · an ended event's results, no reports for the app"
            )
        case .arriving:
            String(
                localized: "Apple’s numbers for the event’s days aren’t here yet. They take 2 to 3 days.",
                comment: "kind:description · an ended event's results"
            )
        case .notKept:
            String(
                localized: "Atlas has no numbers for the event’s days. Apple keeps each day’s file for 35 days.",
                comment: "kind:description · an ended event's results"
            )
        case let .overlaps(name):
            String(
                localized: "“\(name)” ran on the same days, and too few people came for Apple to tell the two apart.",
                comment: "kind:description · an ended event's results"
            )
        }
    }
}
