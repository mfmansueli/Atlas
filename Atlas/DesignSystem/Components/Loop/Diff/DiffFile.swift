//
//  DiffFile.swift
//  Atlas
//

import Foundation

/// One file a change touched, for `DiffSummary`: its path in the project,
/// the lines added and removed, and an optional neutral pill (“New”, “23
/// languages”).
struct DiffFile: Identifiable, Hashable, Sendable {
    var path: String
    var added: Int
    var removed: Int
    var pill: String?

    var id: String { path }

    /// “OnboardingView.swift, 12 lines added, 3 removed”.
    var accessibilityText: String {
        String(localized: "\(path), \(added) lines added, \(removed) removed", comment: "kind:accessibility-label")
    }
}
