//
//  AppSession+CampaignLinks.swift
//  Atlas
//

import Foundation

extension AppSession {
    /// The account in use, as campaign links know it: every key of a team
    /// shares its provider number. A key without a team stands for itself.
    var campaignLinkAccount: CampaignLinkAccount? {
        guard let credentials, let account else { return nil }
        let issuer: String? = credentials.issuerID
        let id = issuer.flatMap { $0.isEmpty ? nil : $0 } ?? "key:\(credentials.keyID)"
        return CampaignLinkAccount(id: id, name: account.name)
    }
}
