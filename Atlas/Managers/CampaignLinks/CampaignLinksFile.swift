//
//  CampaignLinksFile.swift
//  Atlas
//

import Foundation

/// What the store keeps on disk: provider numbers by account, links by app.
struct CampaignLinksFile: Codable, Hashable, Sendable {
    var providers: [CampaignLinkAccount.ID: String] = [:]
    var apps: [StoreApp.ID: AppCampaignLinks] = [:]
}
