//
//  CampaignLinkPage.swift
//  Atlas
//

import Foundation

/// The custom product page a campaign link opens; no page is the app's own.
struct CampaignLinkPage: Identifiable, Codable, Hashable, Sendable {
    /// Apple's ID of the page, the link's `ppid`.
    var id: String
    var name: String
}
