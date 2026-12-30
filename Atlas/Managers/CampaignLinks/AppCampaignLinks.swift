//
//  AppCampaignLinks.swift
//  Atlas
//

import Foundation

/// One app's campaign links on this Mac.
struct AppCampaignLinks: Codable, Hashable, Sendable {
    /// For Activity and its export, which name the app.
    var appName = ""
    var links: [CampaignLink] = []
    /// Names taken off the list: a link found in Apple's reports would come
    /// back with every report otherwise.
    var hidden: Set<String> = []
    var suggestions: [CampaignLinkSuggestion] = []

    var isEmpty: Bool { links.isEmpty && hidden.isEmpty && suggestions.isEmpty }

    func link(named name: String) -> CampaignLink? {
        let key = CampaignLinkName.key(name)
        return links.first { $0.id == key }
    }
}
