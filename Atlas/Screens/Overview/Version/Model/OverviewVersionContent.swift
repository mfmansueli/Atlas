//
//  OverviewVersionContent.swift
//  Atlas
//

import Foundation

/// What the version card says: how far the version is, the one thing to do
/// next, and rows only when something is missing.
struct OverviewVersionContent: Hashable, Sendable {
    /// "1.4": the one it's about, also while only Atlas has it.
    var version = ""
    var steps: [OverviewVersionStep]
    var title: String
    var sentence: String
    var buttons: [OverviewVersionButton] = []
    var groups: [OverviewRowGroup] = []
}
