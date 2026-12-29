//
//  OverviewVersionRequest.swift
//  Atlas
//

import Foundation

/// A click on the sidebar's version footer, for the Overview to carry out:
/// to the top, where the version card is, and its button's action.
struct OverviewVersionRequest: Identifiable, Hashable, Sendable {
    let id = UUID()
    /// Nil only shows the card.
    var action: VersionStatusSummary.Action?
}
