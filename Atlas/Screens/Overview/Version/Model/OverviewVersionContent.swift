//
//  OverviewVersionContent.swift
//  Atlas
//

import Foundation

/// What the version card says: how far the version is, the one thing to do
/// next, and rows only when something is missing.
struct OverviewVersionContent: Hashable, Sendable {
    var steps: [OverviewVersionStep]
    var title: String
    var sentence: String
    var buttons: [OverviewVersionButton] = []
    var groups: [OverviewRowGroup] = []
}
