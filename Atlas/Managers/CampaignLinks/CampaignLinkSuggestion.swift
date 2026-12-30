//
//  CampaignLinkSuggestion.swift
//  Atlas
//

import Foundation

/// A link an assistant suggests (`propose_campaign_link`). It waits in
/// Analytics → Links until the person makes it or dismisses it.
struct CampaignLinkSuggestion: Identifiable, Codable, Hashable, Sendable {
    var id = UUID()
    var name: String
    var page: CampaignLinkPage?
    /// Why, at most 110 characters.
    var why: String
    /// e.g. "Claude Code".
    var client: String
    /// How sure the assistant is, and details on demand.
    var layers: SuggestionLayers?
    var receivedAt = Date.now
}
