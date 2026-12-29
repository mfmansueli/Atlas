//
//  PrivacyWorksheetStatus.swift
//  Atlas
//

import Foundation

/// Where App Privacy stands, for the page's pill and the page strip:
/// Not started → In progress → Done → Marked published, and Out
/// of date when App Store Connect may no longer match.
enum PrivacyWorksheetStatus: Hashable, Sendable {
    case notStarted
    case inProgress
    /// Done here; not in App Store Connect yet.
    case done
    case published(Date)
    /// Marked published on that date, but changed since.
    case outOfDate(Date)

    var title: String {
        switch self {
        case .notStarted: String(localized: "Not started")
        case .inProgress: String(localized: "In progress")
        case .done: String(localized: "Worksheet done · not in App Store Connect yet")
        case let .published(date): String(localized: "Marked published \(date.formatted(date: .abbreviated, time: .omitted))")
        case .outOfDate: String(localized: "Out of date with App Store Connect")
        }
    }

    /// Not started and out of date need attention.
    var needsAttention: Bool {
        switch self {
        case .notStarted, .outOfDate: true
        case .inProgress, .done, .published: false
        }
    }
}
