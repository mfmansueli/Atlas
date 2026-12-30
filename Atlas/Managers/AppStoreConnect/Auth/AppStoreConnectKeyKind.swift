//
//  AppStoreConnectKeyKind.swift
//  Atlas
//

import Foundation

/// The two App Store Connect API keys Atlas connects with (README-DS §27).
/// A team key belongs to the account and an Admin makes it; an individual
/// key belongs to one person, does what they can do there, and has no
/// Issuer ID: its tokens say `sub: "user"` instead.
enum AppStoreConnectKeyKind: String, CaseIterable, Codable, Hashable, Sendable {
    case team
    case individual

    /// The segment on Connect.
    var title: String {
        switch self {
        case .team: String(localized: "Team key", comment: "kind:label")
        case .individual: String(localized: "My own key", comment: "kind:label · the segment for an individual API key on Connect")
        }
    }

    /// The same key once it's saved, after its ID in Settings → Accounts.
    var accountTitle: String {
        switch self {
        case .team: String(localized: "Team key", comment: "kind:label")
        case .individual: String(localized: "Your own key", comment: "kind:label · an individual API key in Settings → Accounts")
        }
    }

    /// Apple's documentation rules sales reports, finance reports and
    /// provisioning out for individual keys: the only thing decided
    /// without asking. Everything else waits for Apple's answer.
    var canReadSales: Bool { self == .team }
}
