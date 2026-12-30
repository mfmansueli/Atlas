//
//  CampaignLink.swift
//  Atlas
//

import Foundation

/// A campaign link made in Atlas and kept on this Mac: its name, the page
/// it opens and the day it was made. The address is made from them and the
/// account's provider number (`CampaignLinkAddress`); nothing about it is
/// in App Store Connect until people use it.
struct CampaignLink: Identifiable, Codable, Hashable, Sendable {
    var name: String
    /// nil opens the app's own page.
    var page: CampaignLinkPage?
    var madeOn: Date

    /// One link per name.
    var id: String { CampaignLinkName.key(name) }
}
