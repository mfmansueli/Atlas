//
//  AppWorkspaceSection+ShownIn.swift
//  Atlas
//

import Foundation

extension AppWorkspaceSection {
    /// The sections that show something this one writes, itself included:
    /// what a push that changed it makes them read again. A section that
    /// starts showing another's data goes here, or it stays old until
    /// Refresh. Submit and the sidebar's version aren't here: they're read
    /// after every push. App Review's risks forget what they read after
    /// every push too (`ReviewRiskFollower`).
    var shownIn: Set<AppWorkspaceSection> {
        switch self {
        // The texts: Overview's preview, the languages a set needs, the
        // privacy policy's URL, the default page, what a nomination says.
        // Its versions show in all of them.
        case .storePage: [.storePage, .overview, .screenshots, .productPages, .nominations, .appInformation, .analytics]
        // Overview's preview, and the sets a product page starts from.
        case .screenshots: [.screenshots, .overview, .productPages, .analytics]
        // A nomination's links.
        case .productPages: [.productPages, .nominations]
        // A nomination's events.
        case .inAppEvents: [.inAppEvents, .nominations]
        // The privacy policy's URL is the Store Page's too.
        case .appInformation: [.appInformation, .storePage, .overview]
        // In-App Texts has a row per product.
        case .subscriptionPricing: [.subscriptionPricing, .storePage, .analytics]
        case .overview, .nominations, .reviews, .analytics: [self]
        }
    }
}
