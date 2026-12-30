//
//  CampaignLinkAccount.swift
//  Atlas
//

import Foundation

/// The developer account a provider number belongs to: its team (the API
/// key's issuer), whichever of its keys is in use.
struct CampaignLinkAccount: Identifiable, Hashable, Sendable {
    var id: String
    /// "Northpier Studio".
    var name: String
}
