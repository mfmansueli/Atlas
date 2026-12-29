//
//  OverviewNumberTileContent.swift
//  Atlas
//

import Foundation

/// One of the three numbers: its name, the value (with the one before, when
/// a change moved it) and what it means in a few words.
struct OverviewNumberTileContent: Identifiable, Hashable, Sendable {
    enum Kind: String, CaseIterable, Hashable, Sendable {
        case downloads
        case pageOpens
        case trials
    }

    var kind: Kind
    var value: String
    /// "14%", before the arrow; nil when nothing moved it.
    var oldValue: String?
    /// The caption's first words in amber: "Fell by half". Words, not only
    /// a color.
    var warning: String?
    var caption: String
    /// Too few people to say, or a number Apple hasn't sent: never a 0.
    var isQuiet = false

    var id: Kind { kind }

    var title: String {
        switch kind {
        case .downloads: String(localized: "Downloads", comment: "kind:label · an Overview number")
        case .pageOpens: String(localized: "Opened the page from search", comment: "kind:label · an Overview number, people who opened the App Store page")
        case .trials: String(localized: "Started a free trial", comment: "kind:label · an Overview number")
        }
    }

    /// The Analytics view behind it.
    var tab: AnalyticsTab {
        switch kind {
        case .downloads: .overview
        case .pageOpens: oldValue == nil ? .breakDown : .afterChanges
        case .trials: .subscriptions
        }
    }

    /// "Opened the page from search. From 14% to 7%. Fell by half since
    /// the new screenshots".
    var accessibilityText: String {
        let number = oldValue.map { old in
            String(localized: "From \(old) to \(value)", comment: "kind:accessibility-label · an Overview number that moved")
        } ?? (value == Self.unread ? String(localized: "No number yet", comment: "kind:accessibility-label · an Overview number that couldn’t be read") : value)
        let words = [warning, caption].compactMap(\.self).joined(separator: " ")
        return "\(title). \(number). \(words)"
    }

    /// What stands where a number couldn't be read.
    static let unread = "—"
}
