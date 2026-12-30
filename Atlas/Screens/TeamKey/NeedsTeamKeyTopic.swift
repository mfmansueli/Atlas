//
//  NeedsTeamKeyTopic.swift
//  Atlas
//

import Foundation

/// What an own key can't read, in `NeedsTeamKeyView`.
enum NeedsTeamKeyTopic: Hashable, Sendable {
    /// Sales and subscribers, which Apple documents as team keys only.
    case subscriptions
    /// A page Apple refused (403).
    case page(AppWorkspaceSection)
    /// A page of App Information Apple refused, while the others work.
    case appInformationPage(AppInformationPage)

    var title: String {
        switch self {
        case .subscriptions:
            String(localized: "Subscriptions need a team key", comment: "kind:empty-title · Analytics → Subscriptions with your own key")
        case .page, .appInformationPage:
            String(localized: "This page needs a team key", comment: "kind:empty-title · a page Apple refused your own key")
        }
    }

    var text: String {
        switch self {
        case .subscriptions:
            String(
                localized: "Apple keeps sales and subscribers for team keys. Visits, downloads and reviews still work with yours.",
                comment: "kind:description · Analytics → Subscriptions with your own key"
            )
        case .page, .appInformationPage:
            String(
                localized: "Apple refused your own key for \(pageName). The other pages still work with yours.",
                comment: "kind:description · a page Apple refused your own key, “Apple refused your own key for Nominations.”"
            )
        }
    }

    /// The message to paste for whoever is an Admin: what to make, where,
    /// with which access and what to hand over.
    var adminMessage: String {
        let why = switch self {
        case .subscriptions:
            String(
                localized: "Atlas needs a team key to read our sales and subscribers: Apple doesn’t give them to individual keys.",
                comment: "kind:other · message to an Admin"
            )
        case .page, .appInformationPage:
            String(
                localized: "Atlas needs a team key for \(pageName): Apple refused my individual key.",
                comment: "kind:other · message to an Admin"
            )
        }
        let steps = String(
            localized: """
            In App Store Connect, open Users and Access → Integrations → App Store Connect API → Team Keys and make one with the Admin role.
            Then share its .p8 file with me in a private way: it downloads only once. I also need its Key ID and the Issuer ID on that page.
            """,
            comment: "kind:other · message to an Admin, where to make the key"
        )
        return why + "\n" + steps
    }

    /// "analytics.subscriptions.needsTeamKey".
    var identifier: String {
        switch self {
        case .subscriptions: "needsTeamKey.subscriptions"
        case let .page(section): "needsTeamKey.\(section.rawValue)"
        case let .appInformationPage(page): "needsTeamKey.appInformation.\(page.rawValue)"
        }
    }

    /// The refused page as its section or card names it.
    private var pageName: String {
        switch self {
        case .subscriptions: AppWorkspaceSection.analytics.toolbarTitle
        case let .page(section): section.toolbarTitle
        case let .appInformationPage(page): page.title
        }
    }
}
